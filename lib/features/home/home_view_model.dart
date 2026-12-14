import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/genre_repository.dart';
import '../../data/repositories/levels_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/play_queue_repository.dart';
import '../../data/repositories/playback_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../domain/engines/virtual_playlists.dart';
import '../../domain/models/play_queue.dart';
import '../../domain/models/playlist_summary.dart';
import '../../domain/models/queue_item.dart';
import '../../domain/models/result.dart';
import '../../domain/models/shuffle_mode.dart';
import '../../domain/models/track.dart';
import '../../shared/error_message.dart';
import '../../shared/playback_error_message.dart';
import '../../l10n/app_text.dart';
import '../../shared/smart_shuffle_notice.dart';
import '../../data/repositories/playlist_cover_repository.dart';

import 'package:flutter/painting.dart';

/// State of Home (screen 1): the "Continue" card, Main and Liked cards,
/// quick Shuffle actions, a summary of the main playlist and "Your
/// playlists".
///
/// Opening Home also syncs the main playlist if it changed (FR-2.2) and
/// then looks up genres of new artists in the background (FR-2.5). The
/// summary and "Continue" read local data only: 0 Spotify calls.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required this._library,
    required this._genres,
    required this._levels,
    required this._playlists,
    required this._settings,
    required this._playback,
    required this._queue,
    this._covers,
  });

  final LibraryRepository _library;
  final GenreRepository _genres;
  final LevelsRepository _levels;
  final PlaylistRepository _playlists;
  final SettingsRepository _settings;
  final PlaybackRepository _playback;
  final PlayQueueRepository _queue;

  /// Playlist covers changed in the app: the cards reload.
  final PlaylistCoverRepository? _covers;

  /// Genres and artists in the summary.
  static const topCount = 5;

  StreamSubscription<int>? _trackCountSub;
  StreamSubscription<int>? _likedCountSub;
  StreamSubscription<void>? _appPlaylistsSub;
  StreamSubscription<void>? _homeSettingsSub;
  StreamSubscription<List<Track>>? _tracksSub;
  StreamSubscription<List<VirtualPlaylist>>? _genresSub;
  StreamSubscription<List<VirtualPlaylist>>? _artistsSub;
  StreamSubscription<PlayQueue>? _queueSub;
  StreamSubscription<CoverChange>? _coversSub;
  bool _disposed = false;

  String _mainName = AppText.current.settingsMainPlaylist;
  String? _mainCoverUrl;
  ImageProvider? _likedCover;
  int _trackCount = 0;
  int _likedCount = 0;
  List<PlaylistSummary> _playlistsList = const [];
  bool _syncing = false;
  bool _loadingPlaylists = false;
  List<Track> _mainTracks = const [];
  bool _tracksLoaded = false;
  List<VirtualPlaylist> _topGenres = const [];
  List<VirtualPlaylist> _topArtists = const [];
  PlayQueue _playQueue = PlayQueue.empty;
  ShuffleMode? _starting;
  String? _syncError;
  String? _playlistsError;

  String get mainName => _mainName;
  String? get mainCoverUrl => _mainCoverUrl;

  /// The Liked page's own cover; null shows the heart.
  ImageProvider? get likedCover => _likedCover;
  int get trackCount => _trackCount;
  int get likedCount => _likedCount;
  List<PlaylistSummary> get playlists => _playlistsList;
  bool get syncing => _syncing;
  bool get loadingPlaylists => _loadingPlaylists;

  /// False until the main tracks came from the database once.
  bool get tracksLoaded => _tracksLoaded;

  /// Total length of the main playlist.
  Duration get totalDuration =>
      _mainTracks.fold(Duration.zero, (total, track) => total + track.duration);

  /// Genres and artists with the most tracks in the main playlist.
  List<VirtualPlaylist> get topGenres => _topGenres;
  List<VirtualPlaylist> get topArtists => _topArtists;

  /// Where the last round started from PlayTier stopped; null when there
  /// is none or it cannot be resumed (FR-18.5).
  QueueItem? get continueItem {
    final queue = _playQueue;
    if (!queue.canJump || queue.contextUri == null) return null;
    return queue.current;
  }

  /// "Playing from" name of [continueItem]'s round.
  String? get continueFrom => _playQueue.name;

  /// The quick Shuffle that is starting, if any.
  ShuffleMode? get starting => _starting;

  bool get canShuffleMain => _mainTracks.isNotEmpty && _starting == null;

  /// The smart shuffle can add suggestions (FR-19.4).
  bool get canSmartShuffle => _playback.canSmartShuffle;
  String? get syncError => _syncError;
  String? get playlistsError => _playlistsError;

  Future<void> init() async {
    _trackCountSub = _library.watchTrackCount().listen((count) {
      _trackCount = count;
      notifyListeners();
    });
    _likedCountSub = _levels.watchLikedCount().listen((count) {
      _likedCount = count;
      notifyListeners();
    });
    // A permanent playlist saved from the preview appears without a manual
    // refresh.
    _appPlaylistsSub = _playlists.watchAppPlaylistChanges().listen(
      (_) => loadPlaylists(),
    );
    // Main playlist or Home option changed in Settings (which also syncs
    // a new main playlist): reload the cards and the grid.
    _homeSettingsSub = _settings.watchHomeSettings().skip(1).listen((_) {
      unawaited(_loadMainInfo());
      unawaited(loadPlaylists());
    });
    _tracksSub = _library.watchTracks().listen((tracks) {
      _mainTracks = tracks;
      _tracksLoaded = true;
      _notify();
    });
    _genresSub = _library.watchGenrePlaylists().listen((genres) {
      _topGenres = genres.take(topCount).toList();
      _notify();
    });
    _artistsSub = _library.watchArtistPlaylists().listen((artists) {
      _topArtists = artists.take(topCount).toList();
      _notify();
    });
    _coversSub = _covers?.changes.listen((change) {
      if (change.playlistId == PlaylistCoverRepository.likedPageId) {
        unawaited(_loadLikedCover());
        return;
      }
      unawaited(_loadMainInfo());
      unawaited(loadPlaylists());
    });
    await _loadLikedCover();
    _playQueue = _queue.current;
    _queueSub = _queue.watch().listen((queue) {
      _playQueue = queue;
      _notify();
    });
    await _loadMainInfo();
    await refresh();
  }

  /// Syncs the main playlist and reloads the grid.
  Future<void> refresh() async {
    await Future.wait([sync(), loadPlaylists()]);
  }

  Future<void> sync() async {
    if (_syncing) return;
    _syncing = true;
    _syncError = null;
    notifyListeners();

    final result = await _library.syncIfChanged();
    if (result case Error(:final error)) {
      final reason = describeError(error, fallback: AppText.current.errorSync);
      _syncError = AppText.current.showingSavedData(reason);
    }
    await _loadMainInfo();

    _syncing = false;
    notifyListeners();

    // Can take minutes (MusicBrainz allows 1 request/s); genres appear
    // through the database streams. Failed artists are retried next sync.
    unawaited(_enrichGenres());
  }

  Future<void> _enrichGenres() async {
    final result = await _genres.enrichMissing();
    if (result case Error(:final error)) {
      debugPrint('Genre enrichment stopped: $error');
    }
  }

  Future<void> loadPlaylists() async {
    if (_loadingPlaylists) return;
    _loadingPlaylists = true;
    _playlistsError = null;
    notifyListeners();

    final result = await _playlists.getHomePlaylists(
      option: await _settings.getHomePlaylistsOption(),
      mainPlaylistId: await _settings.getMainPlaylistId(),
    );
    switch (result) {
      case Ok(:final value):
        _playlistsList = value;
      case Error(:final error):
        _playlistsError = describeError(
          error,
          fallback: AppText.current.errorLoadPlaylists,
        );
    }

    _loadingPlaylists = false;
    _notify();
  }

  /// Shuffles the whole main playlist in [mode] (quick action, FR-4.8).
  /// Returns an error message for the View, or null.
  Future<String?> shuffleMain(ShuffleMode mode) async {
    if (!canShuffleMain) return null;
    _starting = mode;
    _notify();
    final result = await _playback.playShuffled(
      _mainTracks,
      name: _mainName,
      mode: mode,
    );
    _starting = null;
    _notify();
    return switch (result) {
      Ok() when mode.isSmart => smartShuffleNotice(_playback.lastSuggestions),
      Ok() => null,
      Error(:final error) => playbackErrorMessage(error),
    };
  }

  /// Plays [continueItem] again, inside its round. Returns an error
  /// message for the View, or null.
  Future<String?> resume() async {
    if (continueItem == null) return null;
    final result = await _playback.jumpTo(_playQueue.cursor);
    return switch (result) {
      Ok() => null,
      Error(:final error) => playbackErrorMessage(error),
    };
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _loadLikedCover() async {
    final covers = _covers;
    if (covers == null) return;
    final bytes = await covers.likedCover();
    _likedCover = bytes == null ? null : MemoryImage(bytes);
    _notify();
  }

  Future<void> _loadMainInfo() async {
    final info = await _library.getMainPlaylistInfo();
    _mainName = info.name ?? _mainName;
    _mainCoverUrl = info.coverUrl;
    notifyListeners();
  }

  @override
  void dispose() {
    _trackCountSub?.cancel();
    _likedCountSub?.cancel();
    _appPlaylistsSub?.cancel();
    _homeSettingsSub?.cancel();
    _tracksSub?.cancel();
    _genresSub?.cancel();
    _artistsSub?.cancel();
    _queueSub?.cancel();
    _coversSub?.cancel();
    _disposed = true;
    super.dispose();
  }
}
