import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart'
    show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/about_repository.dart';
import '../data/repositories/api_keys_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/discover_parameter_repository.dart';
import '../data/repositories/discover_repository.dart';
import '../data/repositories/genre_repository.dart';
import '../data/repositories/levels_backup_repository.dart';
import '../data/repositories/levels_repository.dart';
import '../data/repositories/lyrics_repository.dart';
import '../data/repositories/library_repository.dart';
import '../data/repositories/play_queue_repository.dart';
import '../data/repositories/playback_cover_repository.dart';
import '../data/repositories/playback_repository.dart';
import '../data/repositories/playlist_repository.dart';
import '../data/repositories/search_repository.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/theme_repository.dart';
import '../data/services/listenbrainz/listenbrainz_service.dart';
import '../data/services/local/app_database.dart';
import '../data/services/local/file_picker_dialogs.dart';
import '../data/services/local/file_service.dart';
import '../data/services/local/secure_storage_service.dart';
import '../data/services/lrclib/lrclib_service.dart';
import '../data/services/music_data/open_music_service.dart';
import '../data/services/musicbrainz/musicbrainz_service.dart';
import '../data/services/playback/app_remote_playback_service.dart';
import '../data/services/playback/connect_playback_service.dart';
import '../data/services/playback/playback_service.dart';
import '../data/services/spotify/spotify_api_service.dart';
import '../data/services/spotify/spotify_auth_service.dart';
import '../data/services/spotify/spotify_http_client.dart';
import '../data/services/spotify/spotify_request_counter.dart';
import '../data/services/wikipedia/wikipedia_service.dart';
import '../features/player/player_view_model.dart';
import '../features/settings/settings_view_model.dart';
import 'config.dart';
import '../data/repositories/smart_playlist_repository.dart';
import '../data/repositories/shuffle_suggestions_repository.dart';
import '../data/repositories/level_widget_repository.dart';
import '../data/services/widget/level_widget_service.dart';
import '../shared/cover_cache.dart';
import '../data/repositories/level_notification_repository.dart';
import '../data/services/notification/level_notification_service.dart';
import '../data/repositories/app_background_repository.dart';
import '../data/repositories/playlist_cover_repository.dart';
import '../features/settings/app_background_view_model.dart';
import '../data/repositories/update_repository.dart';
import '../data/services/github/github_release_service.dart';
import 'app_info.dart';

/// Default cover of the playback playlist (JPEG or PNG; replace the file
/// to change it).
const defaultPlaybackCoverAsset = 'assets/images/playback_cover.png';

/// Creates services and repositories, loads saved state and returns the
/// providers for the root `MultiProvider`.
Future<List<SingleChildWidget>> buildProviders(AppConfig config) async {
  // Services
  final database = AppDatabase();
  final secureStorage = SecureStorageService();
  // Palette and levels files (FR-15, FR-3.5).
  final fileService = FileService(const FilePickerDialogs());
  // MusicBrainz, ListenBrainz, Wikipedia and LRCLIB need no Spotify
  // token: plain client.
  final externalClient = http.Client();
  final musicBrainzService = MusicBrainzService(externalClient);

  // The user's API keys (first launch, Settings → API keys); config.json
  // only gives defaults. Services read the current key on every request.
  late final ApiKeysRepository apiKeysRepository;
  final listenBrainzService = ListenBrainzService(
    externalClient,
    readToken: () => apiKeysRepository.current.listenBrainzToken,
  );
  apiKeysRepository = ApiKeysRepository(
    storage: secureStorage,
    listenBrainz: listenBrainzService,
    defaultSpotifyClientId: config.spotifyClientId,
    defaultListenBrainzToken: config.listenBrainzToken,
  );
  await apiKeysRepository.load();
  String spotifyClientId() => apiKeysRepository.current.spotifyClientId;

  final authService = SpotifyAuthService(config, clientId: spotifyClientId);
  // Free music data for Discover, own parameters and About (v0.8).
  final musicData = OpenMusicService(
    musicBrainz: musicBrainzService,
    listenBrainz: listenBrainzService,
    wikipedia: WikipediaService(externalClient),
  );
  final lrcLibService = LrcLibService(externalClient);

  // Repositories
  final authRepository = AuthRepository(
    authService: authService,
    storage: secureStorage,
  );
  // Debug builds count Spotify requests and log a summary every 5 minutes
  // (NFR-9), to check the API budget (NFR-3).
  final requestCounter = kDebugMode ? SpotifyRequestCounter() : null;
  requestCounter?.startLogging(debugPrint, every: const Duration(minutes: 1));
  final httpClient = SpotifyHttpClient(
    getAccessToken: authRepository.getAccessToken,
    refreshAccessToken: authRepository.refreshAccessToken,
    counter: requestCounter,
  );
  final apiService = SpotifyApiService(httpClient);
  final PlaybackService playbackService;
  if (Platform.isAndroid) {
    final remote = AppRemotePlaybackService(
      config,
      apiService,
      clientId: spotifyClientId,
    );
    // Now Playing and the mini-player catch up with Spotify when the app
    // opens (after login) and when it comes back from the background
    // (lost pushes, dropped connection). After the first frame, so the
    // Android activity is ready.
    void resyncIfLoggedIn() {
      if (!authRepository.isLoggedIn.value) return;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => unawaited(remote.resync()),
      );
      WidgetsBinding.instance.scheduleFrame();
    }

    authRepository.isLoggedIn.addListener(resyncIfLoggedIn);
    AppLifecycleListener(onResume: resyncIfLoggedIn);
    playbackService = remote;
  } else {
    final connect = ConnectPlaybackService(apiService);
    // Slower polling without the focus, none when hidden (FR-11.4).
    // Wayland never reports "minimized", only the lost focus ("inactive").
    AppLifecycleListener(
      onStateChange: (state) {
        if (kDebugMode) debugPrint('Window lifecycle: ${state.name}');
        connect.setWindowState(switch (state) {
          AppLifecycleState.resumed => WindowState.focused,
          AppLifecycleState.inactive => WindowState.unfocused,
          AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached => WindowState.hidden,
        });
      },
    );
    playbackService = connect;
  }
  final settingsRepository = SettingsRepository(database);
  // Update check (FR-23): the latest GitHub Release, once a day.
  final updateRepository = UpdateRepository(
    service: GitHubReleaseService(
      externalClient,
      repository: AppInfo.repository,
    ),
    settings: settingsRepository,
    installedVersion: AppInfo.version,
  );
  final playlistRepository = PlaylistRepository(api: apiService, db: database);
  final levelsRepository = LevelsRepository(database);
  final levelsBackupRepository = LevelsBackupRepository(
    levels: levelsRepository,
    playlists: playlistRepository,
    files: fileService,
  );
  final libraryRepository = LibraryRepository(
    api: apiService,
    db: database,
    settings: settingsRepository,
  );
  final genreRepository = GenreRepository(
    db: database,
    spotify: apiService,
    musicBrainz: musicBrainzService,
    // No tag step: MusicBrainz is already the fallback after Spotify.
  );
  final searchRepository = SearchRepository(api: apiService, db: database);
  final discoverRepository = DiscoverRepository(
    api: apiService,
    db: database,
    // Discover needs ListenBrainz, which needs a token; without it the
    // Discover section asks for one.
    musicData: musicData,
    hasToken: () => apiKeysRepository.current.hasListenBrainzToken,
  );
  final discoverParameterRepository = DiscoverParameterRepository(
    musicData: musicData,
  );
  final aboutRepository = AboutRepository(db: database, musicData: musicData);
  final lyricsRepository = LyricsRepository(
    db: database,
    lrcLib: lrcLibService,
  );
  final playbackCoverRepository = PlaybackCoverRepository(
    api: apiService,
    settings: settingsRepository,
    files: fileService,
    playlists: playlistRepository,
    loadDefault: () async =>
        (await rootBundle.load(defaultPlaybackCoverAsset)).buffer.asUint8List(),
  );
  // Queue sheet (FR-18): follows the player, saved in `settings`.
  final playQueueRepository = PlayQueueRepository(
    db: database,
    states: playbackService.state,
    loggedIn: authRepository.isLoggedIn,
  );
  await playQueueRepository.load();
  final playbackRepository = PlaybackRepository(
    playbackService,
    playlists: playlistRepository,
    levels: levelsRepository,
    cover: playbackCoverRepository,
    playQueue: playQueueRepository,
    // Smart shuffle (FR-19): Discover's cached matches.
    suggestions: ShuffleSuggestionsRepository(
      discover: discoverRepository,
      settings: settingsRepository,
    ),
  );

  // Smart playlists (FR-17): add new matching songs after syncs and
  // genre enrichment.
  final smartPlaylistRepository = SmartPlaylistRepository(
    db: database,
    library: libraryRepository,
    levels: levelsRepository,
    playlists: playlistRepository,
    loggedIn: authRepository.isLoggedIn,
  )..start();

  // Android home screen widget (FR-21): current track and its level.
  final levelWidgetService = LevelWidgetService.forPlatform();
  final levelWidgetRepository = LevelWidgetRepository(
    service: levelWidgetService,
    states: playbackService.state,
    levels: levelsRepository,
    loggedIn: authRepository.isLoggedIn,
    // The covers Home already downloaded (CoverImage's disk cache).
    coverFile: (url) async =>
        (await CoverCache.instance.getSingleFile(url)).path,
  )..start();
  // Android notification with the level (FR-22): same state as the widget.
  final levelNotificationRepository = LevelNotificationRepository(
    service: LevelNotificationService.forPlatform(),
    current: levelWidgetRepository.current,
    levels: levelsRepository,
    settings: settingsRepository,
  );
  unawaited(levelNotificationRepository.start());

  // App-wide ViewModels
  final themeRepository = ThemeRepository(db: database, files: fileService);
  final settingsViewModel = SettingsViewModel(
    settingsRepository,
    themes: themeRepository,
  );
  // Playlist covers and app background, from images on the device.
  final playlistCoverRepository = PlaylistCoverRepository(
    api: apiService,
    files: fileService,
    settings: settingsRepository,
  );
  final appBackgroundViewModel = AppBackgroundViewModel(
    AppBackgroundRepository(settings: settingsRepository, files: fileService),
  );
  final playerViewModel = PlayerViewModel(
    playback: playbackRepository,
    levels: levelsRepository,
    library: libraryRepository,
    loggedIn: authRepository.isLoggedIn,
  );

  await authRepository.init();
  await settingsViewModel.load();
  await appBackgroundViewModel.load();
  unawaited(updateRepository.start());
  playerViewModel.init();

  return [
    Provider.value(value: database),
    Provider.value(value: fileService),
    Provider.value(value: authRepository),
    Provider.value(value: apiKeysRepository),
    Provider.value(value: settingsRepository),
    Provider.value(value: themeRepository),
    Provider.value(value: playlistRepository),
    Provider.value(value: libraryRepository),
    Provider.value(value: genreRepository),
    Provider.value(value: searchRepository),
    Provider.value(value: discoverRepository),
    Provider.value(value: discoverParameterRepository),
    Provider.value(value: levelsRepository),
    Provider.value(value: levelsBackupRepository),
    Provider.value(value: playbackRepository),
    Provider.value(value: playQueueRepository),
    Provider.value(value: smartPlaylistRepository),
    Provider.value(value: levelWidgetService),
    Provider.value(value: levelWidgetRepository),
    Provider.value(value: levelNotificationRepository),
    Provider.value(value: playbackCoverRepository),
    Provider.value(value: playlistCoverRepository),
    Provider.value(value: updateRepository),
    Provider.value(value: aboutRepository),
    Provider.value(value: lyricsRepository),
    ChangeNotifierProvider.value(value: settingsViewModel),
    ChangeNotifierProvider.value(value: playerViewModel),
    ChangeNotifierProvider.value(value: appBackgroundViewModel),
  ];
}
