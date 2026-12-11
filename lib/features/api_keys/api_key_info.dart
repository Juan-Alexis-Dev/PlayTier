import '../../app/app_info.dart';
import '../../app/config.dart';
import '../../data/repositories/api_key_exception.dart';
import '../../domain/models/api_kind.dart';
import '../../shared/error_message.dart';

/// A value the user copies into a website (a redirect URI, the package
/// name…), shown with a copy button.
typedef CopyValue = ({String label, String value});

/// One instruction; [copy] values are shown below it.
typedef SetupStep = ({String text, List<CopyValue> copy});

/// What a key is for, where to get it and what to do, for the first-launch
/// screens and Settings → API keys.
class ApiKeyInfo {
  const ApiKeyInfo._({
    required this.kind,
    required this.title,
    required this.service,
    required this.purpose,
    required this.effort,
    required this.url,
    required this.urlLabel,
    required this.steps,
    required this.fieldLabel,
    required this.fieldHint,
    required this.missingWarning,
  });

  final ApiKind kind;

  /// "Spotify Client ID".
  final String title;

  /// "Spotify": the name used in short messages.
  final String service;

  /// Why PlayTier needs it.
  final String purpose;

  /// How much work it is (only log in, or extra setup).
  final String effort;

  /// Where to get it.
  final String url;
  final String urlLabel;

  final List<SetupStep> steps;
  final String fieldLabel;
  final String fieldHint;

  /// What stops working without it (optional keys only).
  final String? missingWarning;

  static ApiKeyInfo of(ApiKind kind) => switch (kind) {
    ApiKind.spotify => spotify,
    ApiKind.listenBrainz => listenBrainz,
  };

  static const spotify = ApiKeyInfo._(
    kind: ApiKind.spotify,
    title: 'Spotify Client ID',
    service: 'Spotify',
    purpose:
        'PlayTier logs in and controls Spotify through your own '
        'Spotify developer app. It is free and you only set it up once. '
        'A Spotify Premium account is required.',
    effort:
        'Extra setup: about 5 minutes in the Spotify Developer '
        'Dashboard, then log in from PlayTier.',
    url: 'https://developer.spotify.com/dashboard',
    urlLabel: 'Open the Spotify Developer Dashboard',
    steps: [
      (
        text:
            'Log in to the Dashboard with your Spotify account and tap '
            '"Create app". Any name and description work (e.g. "PlayTier").',
        copy: [],
      ),
      (
        text:
            'In "Which API/SDKs are you planning to use?" check Web API '
            'and Android.',
        copy: [],
      ),
      (
        text: 'Add these three Redirect URIs, exactly as written:',
        copy: [
          (
            label: 'Linux and Windows',
            value: AppConfig.defaultRedirectUriDesktop,
          ),
          (label: 'Android', value: AppConfig.defaultRedirectUriAndroid),
          (
            label: 'Android (App Remote)',
            value: AppConfig.defaultRedirectUriAppRemote,
          ),
        ],
      ),
      (
        text:
            'Only if you use Android: in "Android packages" add the '
            'package name and the SHA-1 of the PlayTier release:',
        copy: [
          (label: 'Package name', value: AppInfo.androidPackage),
          (label: 'SHA-1', value: AppInfo.androidReleaseSha1),
        ],
      ),
      (
        text:
            'Save, open "User Management" and add the name and e-mail of '
            'your Spotify account (and of anyone else who will use your '
            'app, up to 5 people).',
        copy: [],
      ),
      (
        text:
            'Copy the Client ID from "Basic Information" and paste it '
            'below. No Client Secret is needed.',
        copy: [],
      ),
    ],
    fieldLabel: 'Client ID',
    fieldHint: '32 letters and numbers',
    missingWarning: null,
  );

  static const listenBrainz = ApiKeyInfo._(
    kind: ApiKind.listenBrainz,
    title: 'ListenBrainz token',
    service: 'ListenBrainz',
    purpose:
        'Discover uses ListenBrainz to find new music from your '
        'artists and genres, music you could like and music outside your '
        'usual taste.',
    effort:
        'Only log in: create a free account (or log in) and copy your '
        'token. No other setup.',
    url: 'https://listenbrainz.org/settings/',
    urlLabel: 'Open ListenBrainz settings',
    steps: [
      (
        text:
            'Log in to listenbrainz.org (it uses a free MusicBrainz '
            'account; create one if you have none).',
        copy: [],
      ),
      (text: 'Open Settings and copy your "User token".', copy: []),
      (text: 'Paste it below.', copy: []),
    ],
    fieldLabel: 'User token',
    fieldHint: 'Paste your ListenBrainz user token',
    missingWarning:
        'Without a token, Discover is not available (New music '
        'from your artists, from your genres, Music you could like, Music '
        'to try and your own artists and genres). Everything else works, '
        'and you can add it later in Settings → API keys.',
  );
}

/// Text for a key that could not be saved.
String apiKeyErrorText(Exception error) => switch (error) {
  ApiKeyException(:final message) => message,
  _ => describeError(error, fallback: 'Could not save the key. Try again.'),
};

/// The key with all but its last 4 characters hidden.
String maskKey(String key) =>
    key.length <= 4 ? '••••' : '${'•' * 8}${key.substring(key.length - 4)}';
