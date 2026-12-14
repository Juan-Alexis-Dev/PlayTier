import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../data/repositories/levels_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playback_cover_repository.dart';
import '../../data/repositories/playback_repository.dart';
import '../../data/repositories/playlist_cover_repository.dart';
import '../../data/services/local/file_service_exception.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../domain/engines/filter_engine.dart';
import '../../domain/engines/playlist_name_generator.dart';
import '../../domain/engines/sort_engine.dart';
import '../../domain/engines/virtual_playlists.dart';
import '../../domain/models/filter_criteria.dart';
import '../../domain/models/like_level.dart';
import '../../domain/models/playlist_draft.dart';
import '../../domain/models/result.dart';
import '../../domain/models/shuffle_mode.dart';
import '../../domain/models/sort_option.dart';
import '../../domain/models/track.dart';
import '../../shared/error_message.dart';
import '../../shared/playback_error_message.dart';
import '../filters/filter_view_model.dart';
import '../../l10n/app_text.dart';
import '../../domain/models/smart_rule.dart';
import '../../domain/models/main_playlist.dart';
import '../../shared/smart_shuffle_notice.dart';

/// State of the playlist screen, for the main playlist (cached in the
/// database), the Liked page ([isLiked], main tracks with level 2–5), a
/// genre or artist virtual playlist ([genre], [artistId], FR-6) or a
/// permanent playlist ([playlistId], read from Spotify).
///
/// [tracks] is the visible list: the playlist after [shownLevels] (Liked
/// only, FR-7.2), [criteria] (FR-5.2) and [sort] (FR-5.4). A null [sort]
/// keeps the playlist's own order.
class PlaylistViewModel extends ChangeNotifier {
  PlaylistViewModel({
    required this._library,
    required this._levels,
    required this._playback,
    required this._playlists,
    required this._settings,
    this._covers,
    this.playlistId,
    this.isLiked = false,
    this.genre,
    this.artistId,
  }) : assert(
         (playlistId != null ? 1 : 0) +
                 (isLiked ? 1 : 0) +
                 (genre != null ? 1 : 0) +
                 (artistId != null ? 1 : 0) <=
             1,
         'Only one kind of playlist',
       );

  /// Spotify id of a permanent playlist; null for the main playlist and
  /// the virtual playlists.
  final String? playlistId;

  /// The Liked page (FR-7): main tracks with level 2–5, each once.
  final bool isLiked;

  /// Genre virtual playlist (lower-case genre name, FR-6.1).
  final String? genre;

  /// Artist virtual playlist (Spotify artist id, FR-6.2).
  final String? artistId;

  /// Levels the Liked page can show/hide.
  static const likedLevels = {2, 3, 4, 5};

  final LibraryRepository _library;
  final LevelsRepository _levels;
  final PlaybackRepository _playback;
  final PlaylistRepository _playlists;
  final SettingsRepository _settings;

  /// Changes the cover of Spotify playlists; null where it is not offered.
  final PlaylistCoverRepository? _covers;

  final _subscriptions = <StreamSubscription<Object?>>[];

  List<Track> _allTracks = const [];
  List<Track> _tracks = const [];
  Map<String, String> _artistNames = const {};
  Map<String, List<String>> _genresByArtist = const {};
  Map<String, int> _levelsById = const {};
  FilterCriteria _criteria = FilterCriteria.empty;
  SortOption? _sort;
  ShuffleMode _shuffleMode = ShuffleMode.byLevels;
  Set<int> _shownLevels = likedLevels;

  late String _name = isLiked
      ? AppText.current.homeLiked
      : isMain
      ? AppText.current.settingsMainPlaylist
      : genre != null
      ? VirtualPlaylists.genreName(genre!)
      : AppText.current.playlistKindPlaylist;
  String? _coverUrl;
  String? _mainId;
  ImageProvider? _ownCover;
  bool _changingCover = false;
  bool _loaded = false;
  bool _syncing = false;
  int _starting = 0;
  int _shuffling = 0;
  String? _errorMessage;

  /// Visible tracks (filtered and sorted).
  List<Track> get tracks => _tracks;

  /// Index in [tracks] of the track with [trackId] (the one Spotify is
  /// playing), or null when it is not shown here (FR-11.11).
  int? indexOfTrack(String? trackId) {
    if (trackId == null) return null;
    final index = _tracks.indexWhere((t) => t.id == trackId);
    return index < 0 ? null : index;
  }

  /// Every track of the playlist (Liked: every liked track), before
  /// filters.
  int get totalCount => _baseTracks.length;

  FilterCriteria get criteria => _criteria;
  SortOption? get sort => _sort;

  /// Mode of the Shuffle button: the last one used, in any playlist
  /// (FR-4.8).
  ShuffleMode get shuffleMode => _shuffleMode;

  bool get isMain =>
      playlistId == null && !isLiked && genre == null && artistId == null;

  /// Liked, genre and artist playlists exist only in the app (no Spotify
  /// playlist to play, nothing to add music to).
  bool get isVirtual => isLiked || genre != null || artistId != null;

  /// "Add music" is hidden in virtual playlists (FR-9.5).
  bool get canAddMusic => !isVirtual;

  /// Ids of every track of the playlist, before filters ("Add music"
  /// shows them as already added).
  Set<String> get trackIds => {for (final t in _allTracks) t.id};

  /// Main and virtual playlists come from the database.
  bool get _fromDatabase => playlistId == null;

  /// Liked page: levels currently shown (all of 2–5 by default).
  Set<int> get shownLevels => _shownLevels;

  /// True when filters or a custom order change what is shown.
  bool get isCustomized => _criteria.isNotEmpty || _sort != null;

  /// Artist playlists use the artist's name once it is known.
  String get name => artistId != null
      ? _artistNames[artistId] ?? AppText.current.playlistKindArtist
      : _name;

  String? get coverUrl => _coverUrl;

  /// Genre and artist playlists: up to 4 covers of their tracks for a
  /// mosaic (like their card); empty otherwise.
  List<String> get coverUrls {
    if (genre == null && artistId == null) return const [];
    final urls = <String>[];
    for (final track in _baseTracks) {
      final url = track.coverUrl;
      if (url != null && !urls.contains(url)) urls.add(url);
      if (urls.length == VirtualPlaylists.maxCovers) break;
    }
    return urls;
  }

  /// False until the first list arrived.
  bool get loaded => _loaded;
  bool get syncing => _syncing;

  /// True while playback is being prepared.
  bool get starting => _starting > 0;

  /// While a Shuffle is starting (the smart ones search first): the
  /// Shuffle button shows progress.
  bool get shuffling => _shuffling > 0;
  String? get errorMessage => _errorMessage;

  Duration get totalDuration =>
      _tracks.fold(Duration.zero, (sum, track) => sum + track.duration);

  /// Like level of [track]; null when it is not in the main playlist
  /// (every main track has a level row after sync), so it cannot be rated.
  int? levelOf(Track track) => _levelsById[track.id];

  /// Sets the like level of [track] without playing it. The list, Liked
  /// and the shuffle update through the levels stream. Returns an error
  /// message, or null.
  Future<String?> setLevel(Track track, int level) async {
    if (levelOf(track) == null) return null;
    final result = await _levels.setLevel(track.id, LikeLevel(level));
    return switch (result) {
      Ok() => null,
      Error() => AppText.current.errorSaveLevel,
    };
  }

  /// Tracks can be removed from the main playlist and from playlists read
  /// from Spotify (permanent or the user's own); not from Liked, Genres or
  /// Artists, which only show the main playlist.
  bool get canRemove => isMain || playlistId != null;

  /// Removes [track] from this playlist in Spotify. Returns an error
  /// message, or null.
  ///
  /// Main: its level and its place in Genres/Artists go too (FR-2.4); the
  /// list updates through the database. Other playlists: the track leaves
  /// the list shown, without reading the playlist again.
  Future<String?> removeTrack(Track track) async {
    if (!canRemove) return null;
    final id = playlistId;
    final result = id == null
        ? await _library.removeFromMain(track)
        : await _playlists.removeTrack(id, track.uri);
    if (result is Error) return AppText.current.errorRemoveTrack;
    if (id != null) {
      _allTracks = [
        for (final t in _allTracks)
          if (t.uri != track.uri) t,
      ];
      _refresh();
    }
    return null;
  }

  /// Adds [track] to Spotify's queue. Returns an error message, or null.
  Future<String?> addToQueue(Track track) async {
    final result = await _playback.addToQueue(track);
    return switch (result) {
      Ok() => null,
      Error(:final error) => playbackErrorMessage(error),
    };
  }

  /// A Spotify playlist of the user (main, permanent or their own), or the
  /// Liked page (its cover stays on this device); not genre or artist
  /// playlists, nor Liked Songs as the main playlist.
  bool get canChangeCover {
    if (_covers == null) return false;
    if (playlistId != null || isLiked) return true;
    final mainId = _mainId;
    return isMain && mainId != null && !MainPlaylist.isLikedSongs(mainId);
  }

  /// While a new cover is uploading.
  bool get changingCover => _changingCover;

  /// The Liked page's own cover; null shows the default mosaic.
  ImageProvider? get ownCover => _ownCover;

  /// Goes back to the Liked page's default cover. Returns a message for
  /// a snack bar on error.
  Future<String?> removeOwnCover() async {
    final covers = _covers;
    if (covers == null || !isLiked) return null;
    final result = await covers.removeLikedCover();
    if (result is Error) return AppText.current.playlistCoverFailed;
    _ownCover = null;
    notifyListeners();
    return null;
  }

  /// Asks for an image and makes it the playlist's cover in Spotify.
  /// Returns a message for a snack bar, or null when cancelled.
  Future<String?> changeCover() async {
    final covers = _covers;
    if (covers == null || _changingCover) return null;
    if (isLiked) return _changeLikedCover(covers);
    final id = playlistId ?? _mainId;
    if (id == null) return null;
    _changingCover = true;
    notifyListeners();

    final result = await covers.changeCover(id, currentCoverUrl: _coverUrl);
    _changingCover = false;
    final String? message;
    switch (result) {
      case Ok(value: null):
        message = null;
      case Ok(:final value):
        if (value?.coverUrl case final url?) _coverUrl = url;
        message = AppText.current.coverUpdated;
      case Error(:final error):
        message = coverChangeErrorText(error);
    }
    notifyListeners();
    return message;
  }

  Future<String?> _changeLikedCover(PlaylistCoverRepository covers) async {
    _changingCover = true;
    notifyListeners();
    final result = await covers.changeLikedCover();
    _changingCover = false;
    final String? message;
    switch (result) {
      case Ok(value: null):
        message = null;
      case Ok(:final value):
        _ownCover = MemoryImage(value!);
        message = AppText.current.coverUpdated;
      case Error(:final error):
        message = coverChangeErrorText(error);
    }
    notifyListeners();
    return message;
  }

  @visibleForTesting
  static String coverChangeErrorText(Object error) => switch (error) {
    final FileServiceException e => fileErrorText(e),
    CoverException(kind: CoverErrorKind.invalidImage) =>
      AppText.current.coverInvalid,
    CoverException(kind: CoverErrorKind.missingPermission) =>
      AppText.current.playlistCoverNeedsLogin,
    _ => AppText.current.playlistCoverFailed,
  };

  /// Artist names of [track], joined with commas.
  String artistsOf(Track track) => track.artistIds
      .map((id) => _artistNames[id])
      .whereType<String>()
      .join(', ');

  /// Main: listens to the database and checks Spotify for changes.
  /// Permanent: reads the playlist from Spotify. Genres and levels always
  /// come from the database.
  Future<void> init() async {
    // Before the tracks arrive, so the list never shows unsorted first.
    await _loadSort();
    if (_fromDatabase) {
      _subscriptions.addAll([
        _library.watchTracks().listen((tracks) {
          _allTracks = tracks;
          _loaded = true;
          _refresh();
        }),
        _library.watchArtistNames().listen((names) {
          _artistNames = names;
          _refresh();
        }),
      ]);
    }
    _subscriptions.addAll([
      _library.watchArtistGenres().listen((genres) {
        _genresByArtist = genres;
        _refresh();
      }),
      _levels.watchLevels().listen((levels) {
        _levelsById = levels;
        _refresh();
      }),
    ]);
    _shuffleMode = await _settings.getShuffleMode();
    final covers = _covers;
    if (isMain && covers != null) {
      _mainId = await _settings.getMainPlaylistId();
    }
    if (isLiked && covers != null) {
      final bytes = await covers.likedCover();
      if (bytes != null) _ownCover = MemoryImage(bytes);
    }
    notifyListeners();
    if (isMain) await _loadInfo();
    await sync();
  }

  /// A view model for the filter sheet, starting from the current filters.
  FilterViewModel createFilterViewModel() => FilterViewModel(
    tracks: _baseTracks,
    genresByArtist: _genresByArtist,
    artistNames: _artistNames,
    levels: _levelsById,
    initial: _criteria,
  );

  /// The visible list as a draft for the preview screen, named after the
  /// active filters (FR-8.1).
  PlaylistDraft createDraft() {
    final name = PlaylistNameGenerator.generate(
      _criteria,
      artistNames: _artistNames,
      albumNames: {for (final t in _allTracks) t.albumId: t.albumName},
    );
    final fallback = isVirtual && name == PlaylistNameGenerator.fallback;
    return PlaylistDraft(
      name: fallback ? this.name : name,
      tracks: _tracks,
      rule: _smartRule,
    );
  }

  /// What this view takes from the main playlist, for a smart playlist
  /// (FR-17.1): the page plus its filters. On Liked, hidden levels count
  /// as a level filter. Null for a Spotify playlist: new songs of the main
  /// playlist cannot belong to it.
  SmartRule? get _smartRule {
    if (playlistId != null) return null;
    var criteria = _criteria;
    if (isLiked && _shownLevels.length != likedLevels.length) {
      final levels = criteria.levels.isEmpty
          ? _shownLevels
          : criteria.levels.intersection(_shownLevels);
      criteria = criteria.copyWith(levels: levels);
    }
    return SmartRule(source: _sortKey, criteria: criteria);
  }

  void setFilters(FilterCriteria criteria) {
    _criteria = criteria;
    _refresh();
  }

  void clearFilters() => setFilters(FilterCriteria.empty);

  /// Liked page: shows or hides the tracks of [level] (2–5). Only changes
  /// what is shown (FR-7.2).
  void toggleLevel(int level) {
    if (!likedLevels.contains(level)) return;
    final levels = {..._shownLevels};
    if (!levels.remove(level)) levels.add(level);
    _shownLevels = levels;
    _refresh();
  }

  /// Null goes back to the playlist's own order. Remembered for this
  /// playlist (FR-5.6); filters are not (they belong to New subplaylist).
  void setSort(SortOption? sort) {
    _sort = sort;
    _refresh();
    unawaited(_saveSort());
  }

  /// Key of this playlist's saved sort order. The main playlist keeps one
  /// even if another playlist becomes the main one.
  String get _sortKey {
    if (playlistId case final id?) return 'playlist:$id';
    if (isLiked) return 'liked';
    if (genre case final genre?) return 'genre:$genre';
    if (artistId case final id?) return 'artist:$id';
    return 'main';
  }

  Future<void> _loadSort() async {
    try {
      _sort = await _settings.getPlaylistSort(_sortKey);
    } on Exception {
      // Unreadable: the playlist's own order.
    }
  }

  Future<void> _saveSort() async {
    try {
      await _settings.setPlaylistSort(_sortKey, _sort);
    } on Exception {
      // Only the next launch loses it; the list is already sorted.
    }
  }

  /// Main: syncs only if the playlist changed in Spotify; the database
  /// streams then update the list. Permanent: reads it again.
  Future<void> sync() async {
    if (_syncing) return;
    _syncing = true;
    _errorMessage = null;
    notifyListeners();

    if (_fromDatabase) {
      final result = await _library.syncIfChanged();
      if (result case Error(:final error)) {
        final reason = describeError(
          error,
          fallback: AppText.current.errorSync,
        );
        _errorMessage = AppText.current.showingSavedData(reason);
      }
      if (isMain) await _loadInfo();
    } else {
      await _loadPermanent(playlistId!);
    }

    _syncing = false;
    notifyListeners();
  }

  /// Plays what is shown, in the order on screen, from [startIndex].
  ///
  /// Without filters or custom order it plays the playlist itself;
  /// otherwise the visible list is written to the playback playlist and
  /// played from there (temporary, FR-5.5). Virtual playlists have no
  /// Spotify playlist, so they always write the list; neither does Liked
  /// Songs as the main playlist, which Spotify cannot start in order
  /// (FR-16.5). A new tap replaces one still starting.
  Future<void> play({int startIndex = 0}) => _start(() async {
    if (!isCustomized && !isVirtual) {
      final id = playlistId ?? await _settings.getMainPlaylistId();
      if (id == null) return const Result.ok(null);
      if (MainPlaylist.isLikedSongs(id)) {
        return _playback.playTracks(
          _tracks,
          startIndex: startIndex,
          name: name,
        );
      }
      return _playback.playList(
        'spotify:playlist:$id',
        startIndex: startIndex,
        name: name,
        tracks: _tracks,
      );
    }
    return _playback.playTracks(_tracks, startIndex: startIndex, name: name);
  });

  /// Plays the track shown at [index], with the tracks after it (in the
  /// order on screen) as what comes next. The earlier tracks are left out.
  ///
  /// Always written to the playback playlist: the list on screen skips
  /// local files, unplayable tracks and repeated tracks, so its index is
  /// not always the track's position in the Spotify playlist.
  Future<void> playFrom(int index) {
    if (index < 0 || index >= _tracks.length) return Future.value();
    final queue = _tracks.sublist(index);
    return _start(() => _playback.playTracks(queue, name: name));
  }

  /// Shuffle of what is shown (FR-4.1) in [shuffleMode]: normal plays
  /// every visible track once per round; by levels plays it as many times
  /// as its like level. A new order on every tap; the sort order does not
  /// matter.
  /// In the smart mode the suggestions are like the list on screen
  /// (FR-19.2); a round without them says why.
  Future<void> shuffle() async {
    _shuffling++;
    await _start(
      () => _playback.playShuffled(_tracks, name: name, mode: _shuffleMode),
    );
    _shuffling--;
    if (_shuffleMode.isSmart && _errorMessage == null) {
      _errorMessage = smartShuffleNotice(_playback.lastSuggestions);
    }
    notifyListeners();
  }

  /// The smart shuffle can add suggestions (FR-19.4): Discover has its
  /// ListenBrainz token.
  bool get canSmartShuffle => _playback.canSmartShuffle;

  /// Chooses the Shuffle mode, remembers it for every playlist and
  /// shuffles at once (FR-4.8).
  Future<void> shuffleWith(ShuffleMode mode) async {
    if (mode != _shuffleMode) {
      _shuffleMode = mode;
      notifyListeners();
      await _settings.setShuffleMode(mode);
    }
    await shuffle();
  }

  /// Runs a Play/Shuffle request. Taps are not blocked while one is
  /// starting: `PlaybackRepository` lets the newest one win.
  Future<void> _start(Future<Result<void>> Function() request) async {
    if (_tracks.isEmpty) return;
    _starting++;
    _errorMessage = null;
    notifyListeners();

    final result = await request();
    if (result case Error(:final error)) {
      _errorMessage = playbackErrorMessage(error);
    }

    _starting--;
    notifyListeners();
  }

  /// The playlist before any filter. Liked: main tracks with level 2–5.
  /// Genre: main tracks with an artist of that genre. Artist: main tracks
  /// of that artist, featured included.
  List<Track> get _baseTracks {
    final genre = this.genre;
    final artistId = this.artistId;
    if (isLiked) {
      return [
        for (final t in _allTracks)
          if ((_levelsById[t.id] ?? 1) >= 2) t,
      ];
    }
    if (genre != null) {
      return [
        for (final t in _allTracks)
          if (t.artistIds.any(
            (id) => _genresByArtist[id]?.contains(genre) ?? false,
          ))
            t,
      ];
    }
    if (artistId != null) {
      return [
        for (final t in _allTracks)
          if (t.artistIds.contains(artistId)) t,
      ];
    }
    return _allTracks;
  }

  void _refresh() {
    final base = isLiked
        ? [
            for (final t in _baseTracks)
              if (_shownLevels.contains(_levelsById[t.id])) t,
          ]
        : _baseTracks;
    final filtered = FilterEngine.apply(
      base,
      _criteria,
      genresByArtist: _genresByArtist,
      levels: _levelsById,
    );
    final sort = _sort;
    _tracks = sort == null
        ? filtered
        : SortEngine.sort(
            filtered,
            sort,
            artistNames: _artistNames,
            levels: _levelsById,
          );
    notifyListeners();
  }

  Future<void> _loadPermanent(String id) async {
    final result = await _playlists.getPlaylistContent(id);
    switch (result) {
      case Ok(:final value):
        _name = value.name;
        _coverUrl = value.coverUrl;
        _artistNames = value.artistNames;
        _allTracks = value.tracks;
        _refresh();
      case Error(:final error):
        _errorMessage = describeError(
          error,
          fallback: AppText.current.errorLoadPlaylist,
        );
    }
    _loaded = true;
  }

  Future<void> _loadInfo() async {
    final info = await _library.getMainPlaylistInfo();
    _name = info.name ?? _name;
    _coverUrl = info.coverUrl;
    notifyListeners();
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
