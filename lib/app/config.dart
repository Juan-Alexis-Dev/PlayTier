import 'dart:io' show Platform;

/// App configuration read at compile time.
///
/// Optional values come from `config.json` (git-ignored) passed with:
///
/// ```bash
/// flutter run --dart-define-from-file=config.json
/// ```
///
/// See `config.example.json`. The Spotify Client ID and the ListenBrainz
/// token are only **defaults** for the first-launch screens: users enter
/// their own keys in the app (`ApiKeysRepository`), so public builds are
/// made without `config.json`. The redirect URIs have fixed defaults.
class AppConfig {
  const AppConfig({
    required this.spotifyClientId,
    required this.spotifyRedirectUriDesktop,
    required this.spotifyRedirectUriAndroid,
    required this.spotifyRedirectUriAppRemote,
    required this.lastFmApiKey,
    this.listenBrainzToken = '',
  });

  /// Reads every value from the `--dart-define` environment.
  ///
  /// Missing keys become empty strings; check [missingKeys] at startup.
  const AppConfig.fromEnvironment()
      : spotifyClientId = const String.fromEnvironment('SPOTIFY_CLIENT_ID'),
        spotifyRedirectUriDesktop = const String.fromEnvironment(
          'SPOTIFY_REDIRECT_URI_DESKTOP',
          defaultValue: defaultRedirectUriDesktop,
        ),
        spotifyRedirectUriAndroid = const String.fromEnvironment(
          'SPOTIFY_REDIRECT_URI_ANDROID',
          defaultValue: defaultRedirectUriAndroid,
        ),
        spotifyRedirectUriAppRemote = const String.fromEnvironment(
          'SPOTIFY_REDIRECT_URI_APP_REMOTE',
          defaultValue: defaultRedirectUriAppRemote,
        ),
        lastFmApiKey = const String.fromEnvironment('LASTFM_API_KEY'),
        listenBrainzToken =
            const String.fromEnvironment('LISTENBRAINZ_TOKEN');

  /// Redirect URIs every user registers in their Spotify app (shown on
  /// the first-launch Spotify screen).
  static const defaultRedirectUriDesktop = 'http://127.0.0.1:43821/callback';
  static const defaultRedirectUriAndroid = 'playtier://callback';
  static const defaultRedirectUriAppRemote = 'playtier://app-remote';

  /// Default Client ID of the Spotify developer app (may be empty).
  final String spotifyClientId;

  /// Loopback redirect for desktop login (e.g. `http://127.0.0.1:43821/callback`).
  final String spotifyRedirectUriDesktop;

  /// Custom-scheme redirect for Android login (e.g. `playtier://callback`).
  final String spotifyRedirectUriAndroid;

  /// Redirect used by the Android App Remote SDK (e.g. `playtier://app-remote`).
  final String spotifyRedirectUriAppRemote;

  /// Last.fm API key (needed from v0.4 for genres and Discover).
  final String lastFmApiKey;

  /// ListenBrainz user token (free account, listenbrainz.org/settings).
  /// Needed for Discover since v0.8: ListenBrainz asks for a token on the
  /// endpoints Discover uses.
  final String listenBrainzToken;

  /// True when the ListenBrainz token is set.
  bool get hasListenBrainzToken => listenBrainzToken.isNotEmpty;

  /// Login redirect URI for the current platform.
  String get spotifyRedirectUri =>
      Platform.isAndroid ? spotifyRedirectUriAndroid : spotifyRedirectUriDesktop;

  /// True when the Last.fm key is set.
  bool get hasLastFmKey => lastFmApiKey.isNotEmpty;

  /// Names of the required keys that are empty (only possible when
  /// `config.json` sets a redirect URI to ""). The Spotify Client ID is
  /// entered in the app.
  List<String> get missingKeys => [
        if (spotifyRedirectUriDesktop.isEmpty) 'SPOTIFY_REDIRECT_URI_DESKTOP',
        if (spotifyRedirectUriAndroid.isEmpty) 'SPOTIFY_REDIRECT_URI_ANDROID',
        if (spotifyRedirectUriAppRemote.isEmpty)
          'SPOTIFY_REDIRECT_URI_APP_REMOTE',
      ];

  /// True when every required key is set.
  bool get isValid => missingKeys.isEmpty;
}