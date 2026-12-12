import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/genre_repository.dart';
import '../../data/repositories/library_repository.dart';
import '../../data/repositories/playlist_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../../domain/models/home_playlists_option.dart';
import '../../domain/models/playlist_summary.dart';
import '../../domain/models/result.dart';
import '../../shared/error_message.dart';
import '../../l10n/app_text.dart';

/// Settings → Account and Library (FR-1.5): log out, main playlist, Home
/// playlists option and manual sync.
class LibrarySettingsViewModel extends ChangeNotifier {
  LibrarySettingsViewModel({
    required this._auth,
    required this._settings,
    required this._library,
    required this._playlists,
    required this._genres,
  });

  final AuthRepository _auth;
  final SettingsRepository _settings;
  final LibraryRepository _library;
  final PlaylistRepository _playlists;
  final GenreRepository _genres;

  String? _mainPlaylistId;
  String? _mainName;
  HomePlaylistsOption _homeOption = HomePlaylistsOption.appOnly;
  DateTime? _lastSyncedAt;
  bool _syncing = false;
  bool _loadingChoices = false;
  bool _disposed = false;

  String? get mainPlaylistId => _mainPlaylistId;

  /// Name of the main playlist, if known.
  String? get mainName => _mainName;

  HomePlaylistsOption get homeOption => _homeOption;

  /// Last download of the main playlist; null if never.
  DateTime? get lastSyncedAt => _lastSyncedAt;

  /// True while syncing (manual sync or after changing the main playlist).
  bool get syncing => _syncing;

  /// True while the user's playlists are loaded for the chooser.
  bool get loadingChoices => _loadingChoices;

  Future<void> init() async {
    _mainPlaylistId = await _settings.getMainPlaylistId();
    _mainName = (await _settings.getMainPlaylistInfo()).name;
    _homeOption = await _settings.getHomePlaylistsOption();
    _lastSyncedAt = await _library.getLastSyncedAt();
    _notify();
  }

  /// Downloads the main playlist even if its snapshot did not change.
  /// Returns a message for a snack bar.
  Future<String> syncNow() async {
    if (_syncing) return AppText.current.syncAlready;
    return _sync(success: AppText.current.syncMainDone);
  }

  /// "Your playlists" in Home: only app playlists, or also the others.
  Future<void> setHomeOption(HomePlaylistsOption option) async {
    if (option == _homeOption) return;
    _homeOption = option;
    _notify();
    await _settings.setHomePlaylistsOption(option);
  }

  /// The user's own playlists to choose the main one from (1–2 Spotify
  /// requests). Null on error.
  Future<List<PlaylistSummary>?> loadChoices() async {
    _loadingChoices = true;
    _notify();
    final result = await _playlists.getOwnedSpotifyPlaylists();
    _loadingChoices = false;
    _notify();
    return switch (result) {
      Ok(:final value) => [
        for (final p in value)
          if (p.name != PlaylistRepository.playbackPlaylistName) p,
      ],
      Error() => null,
    };
  }

  /// Makes [playlist] the main playlist and downloads it. Tracks that are
  /// not in it leave the library with their levels (FR-2.4). Returns a
  /// message for a snack bar, or null if nothing changed.
  Future<String?> changeMainPlaylist(PlaylistSummary playlist) async {
    if (playlist.id == _mainPlaylistId || _syncing) return null;

    // Info first: Home reloads when the id changes and reads it.
    await _settings.setMainPlaylistInfo(
      name: playlist.name,
      coverUrl: playlist.coverUrl,
    );
    await _settings.setMainPlaylistId(playlist.id);
    _mainPlaylistId = playlist.id;
    _mainName = playlist.name;
    _notify();

    return _sync(success: AppText.current.syncMainChanged(playlist.name));
  }

  /// Logs out. The router goes to onboarding; local data stays.
  Future<void> logout() => _auth.logout();

  Future<String> _sync({required String success}) async {
    _syncing = true;
    _notify();

    final result = await _library.syncIfChanged(force: true);
    _lastSyncedAt = await _library.getLastSyncedAt();
    _mainName = (await _settings.getMainPlaylistInfo()).name ?? _mainName;
    _syncing = false;
    _notify();

    switch (result) {
      case Ok():
        // Genres of new artists, in the background (FR-2.5).
        unawaited(_genres.enrichMissing());
        return success;
      case Error(:final error):
        return describeError(error, fallback: AppText.current.errorSync);
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
