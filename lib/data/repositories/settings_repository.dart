import 'dart:convert';

import '../../domain/models/app_language.dart';
import '../../domain/models/home_playlists_option.dart';
import '../../domain/models/shuffle_mode.dart';
import '../../domain/models/sort_option.dart';
import '../services/local/app_database.dart';
import '../../domain/models/app_theme_mode.dart';

/// App settings stored as key-value rows in the `settings` table.
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const _mainPlaylistIdKey = 'main_playlist_id';
  static const _mainPlaylistNameKey = 'main_playlist_name';
  static const _mainPlaylistCoverKey = 'main_playlist_cover';
  static const _homePlaylistsKey = 'home_playlists';
  static const _paletteKey = 'palette';
  static const _onboardingDoneKey = 'onboarding_done';
  static const _lyricsEnabledKey = 'lyrics_enabled';
  static const _levelNotificationKey = 'level_notification';
  static const _appBackgroundKey = 'app_background';
  static const _likedCoverKey = 'liked_cover';
  static const _updateCheckKey = 'update_check';
  static const _updateCheckedAtKey = 'update_checked_at';
  static const _updateLatestKey = 'update_latest';
  static const _playbackCoverKey = 'playback_cover';
  static const _playbackCoverUploadedKey = 'playback_cover_uploaded';
  static const _shuffleModeKey = 'shuffle_mode';
  static const _languageKey = 'language';
  static const _themeModeKey = 'theme_mode';
  static const _dismissedSuggestionsKey = 'dismissed_suggestions';

  /// Most "Not interested" tracks kept; the oldest are forgotten.
  static const maxDismissedSuggestions = 2000;
  static const _playlistSortPrefix = 'playlist_sort:';

  Future<String?> getMainPlaylistId() => _get(_mainPlaylistIdKey);

  Future<void> setMainPlaylistId(String id) => _set(_mainPlaylistIdKey, id);

  /// Name and cover of the main playlist, saved on every sync check.
  Future<({String? name, String? coverUrl})> getMainPlaylistInfo() async {
    final name = await _get(_mainPlaylistNameKey);
    final cover = await _get(_mainPlaylistCoverKey);
    return (
      name: name,
      coverUrl: cover == null || cover.isEmpty ? null : cover,
    );
  }

  Future<void> setMainPlaylistInfo({
    required String name,
    String? coverUrl,
  }) async {
    await _set(_mainPlaylistNameKey, name);
    await _set(_mainPlaylistCoverKey, coverUrl ?? '');
  }

  /// Defaults to [HomePlaylistsOption.appOnly] when not set.
  Future<HomePlaylistsOption> getHomePlaylistsOption() async =>
      _parseOption(await _get(_homePlaylistsKey));

  /// Main playlist id and Home option now and whenever one of them
  /// changes, so Home reloads after a change in Settings (FR-1.5).
  Stream<({String? mainPlaylistId, HomePlaylistsOption option})>
  watchHomeSettings() {
    final query = _db.select(_db.settings)
      ..where((s) => s.key.isIn([_mainPlaylistIdKey, _homePlaylistsKey]));
    return query.watch().map((rows) {
      final values = {for (final row in rows) row.key: row.value};
      return (
        mainPlaylistId: values[_mainPlaylistIdKey],
        option: _parseOption(values[_homePlaylistsKey]),
      );
    }).distinct();
  }

  static HomePlaylistsOption _parseOption(String? value) =>
      HomePlaylistsOption.values.asNameMap()[value] ??
      HomePlaylistsOption.appOnly;

  Future<void> setHomePlaylistsOption(HomePlaylistsOption option) =>
      _set(_homePlaylistsKey, option.name);

  /// Name of the selected palette, or null for the default.
  Future<String?> getPaletteName() => _get(_paletteKey);

  Future<void> setPaletteName(String name) => _set(_paletteKey, name);

  Future<bool> isOnboardingDone() async =>
      await _get(_onboardingDoneKey) == 'true';

  Future<void> setOnboardingDone(bool done) =>
      _set(_onboardingDoneKey, '$done');

  /// Lyrics button in Now Playing (FR-13). On by default.
  Future<bool> isLyricsEnabled() async =>
      await _get(_lyricsEnabledKey) != 'false';

  Future<void> setLyricsEnabled(bool enabled) =>
      _set(_lyricsEnabledKey, '$enabled');

  /// Android notification with the level (FR-22). Off by default: turning
  /// it on asks Android for permission.
  Future<bool> isLevelNotificationEnabled() async =>
      await _get(_levelNotificationKey) == 'true';

  Future<void> setLevelNotificationEnabled(bool enabled) =>
      _set(_levelNotificationKey, '$enabled');

  /// Last Shuffle mode used (FR-4.8); by levels until one is chosen, as
  /// in v1.0.
  Future<ShuffleMode> getShuffleMode() async =>
      ShuffleMode.values.asNameMap()[await _get(_shuffleModeKey)] ??
      ShuffleMode.byLevels;

  Future<void> setShuffleMode(ShuffleMode mode) =>
      _set(_shuffleModeKey, mode.name);

  /// Language chosen in Settings (FR-20.1); the device's by default.
  Future<AppLanguage> getLanguage() async =>
      AppLanguage.values.asNameMap()[await _get(_languageKey)] ??
      AppLanguage.system;

  Future<void> setLanguage(AppLanguage language) =>
      _set(_languageKey, language.name);

  /// Light or dark mode chosen in Settings (FR-15.1); the device's by
  /// default.
  Future<AppThemeMode> getThemeMode() async =>
      AppThemeMode.values.asNameMap()[await _get(_themeModeKey)] ??
      AppThemeMode.system;

  Future<void> setThemeMode(AppThemeMode mode) =>
      _set(_themeModeKey, mode.name);

  /// Track ids marked "Not interested" in the smart shuffle (FR-19.3).
  Future<Set<String>> getDismissedSuggestions() async =>
      (await _dismissedList()).toSet();

  Future<void> addDismissedSuggestion(String trackId) async {
    final list = [
      for (final id in await _dismissedList())
        if (id != trackId) id,
      trackId,
    ];
    final kept = list.length > maxDismissedSuggestions
        ? list.sublist(list.length - maxDismissedSuggestions)
        : list;
    await _set(_dismissedSuggestionsKey, jsonEncode(kept));
  }

  Future<List<String>> _dismissedList() async {
    final text = await _get(_dismissedSuggestionsKey);
    if (text == null) return const [];
    try {
      final json = jsonDecode(text);
      return json is List
          ? [
              for (final id in json)
                if (id is String) id,
            ]
          : const [];
    } on FormatException {
      return const [];
    }
  }

  /// Sort order saved for the playlist view [key] (FR-5.6); null keeps
  /// the playlist's own order. Saved as `field:direction`.
  Future<SortOption?> getPlaylistSort(String key) async {
    final parts = (await _get('$_playlistSortPrefix$key'))?.split(':');
    if (parts == null || parts.length != 2) return null;
    final field = SortField.values.asNameMap()[parts[0]];
    final direction = SortDirection.values.asNameMap()[parts[1]];
    if (field == null || direction == null) return null;
    return SortOption(field, direction);
  }

  /// Saves the sort order of the playlist view [key]; null (the
  /// playlist's own order) removes it.
  Future<void> setPlaylistSort(String key, SortOption? sort) {
    final dbKey = '$_playlistSortPrefix$key';
    if (sort == null) {
      return (_db.delete(_db.settings)..where((s) => s.key.equals(dbKey))).go();
    }
    return _set(dbKey, '${sort.field.name}:${sort.direction.name}');
  }

  /// Imported cover of the playback playlist (base64 JPEG), or null for
  /// the default one.
  Future<String?> getPlaybackCover() async {
    final value = await _get(_playbackCoverKey);
    return value == null || value.isEmpty ? null : value;
  }

  /// Background image of the app (base64 JPEG), or null for none.
  Future<String?> getAppBackground() async {
    final value = await _get(_appBackgroundKey);
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> setAppBackground(String? jpegBase64) =>
      _set(_appBackgroundKey, jpegBase64 ?? '');

  /// Update check (FR-23.2). On by default.
  Future<bool> isUpdateCheckEnabled() async =>
      await _get(_updateCheckKey) != 'false';

  Future<void> setUpdateCheckEnabled(bool enabled) =>
      _set(_updateCheckKey, '$enabled');

  /// The last update check: when it ran and the latest release it found
  /// (null when the repository had none). Null if it never ran.
  Future<({DateTime at, String? tag, String? url})?>
  getLastUpdateCheck() async {
    final at = DateTime.tryParse(await _get(_updateCheckedAtKey) ?? '');
    if (at == null) return null;
    final latest = await _get(_updateLatestKey);
    final (tag, url) = switch (latest?.split('\n')) {
      [final tag, final url] when tag.isNotEmpty => (tag, url),
      _ => (null, null),
    };
    return (at: at, tag: tag, url: url);
  }

  Future<void> setLastUpdateCheck({
    required DateTime at,
    String? tag,
    String? url,
  }) async {
    await _set(_updateCheckedAtKey, at.toIso8601String());
    await _set(_updateLatestKey, tag == null ? '' : '$tag\n${url ?? ''}');
  }

  /// Own cover of the Liked page (base64 JPEG), or null for the default.
  Future<String?> getLikedCover() async {
    final value = await _get(_likedCoverKey);
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> setLikedCover(String? jpegBase64) =>
      _set(_likedCoverKey, jpegBase64 ?? '');

  /// Saves an imported cover; null goes back to the default one.
  Future<void> setPlaybackCover(String? jpegBase64) =>
      _set(_playbackCoverKey, jpegBase64 ?? '');

  /// Which cover was last uploaded, and to which playlist
  /// (`<playlistId>:<hash>`), so it is uploaded only once.
  Future<String?> getPlaybackCoverUploaded() => _get(_playbackCoverUploadedKey);

  Future<void> setPlaybackCoverUploaded(String key) =>
      _set(_playbackCoverUploadedKey, key);

  Future<String?> _get(String key) async {
    final row = await (_db.select(
      _db.settings,
    )..where((s) => s.key.equals(key))).getSingleOrNull();
    return row?.value;
  }

  Future<void> _set(String key, String value) {
    return _db
        .into(_db.settings)
        .insertOnConflictUpdate(
          SettingsCompanion.insert(key: key, value: value),
        );
  }
}
