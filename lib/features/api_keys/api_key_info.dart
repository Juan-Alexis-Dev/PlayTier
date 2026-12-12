import '../../app/app_info.dart';
import '../../app/config.dart';
import '../../data/repositories/api_key_exception.dart';
import '../../domain/models/api_kind.dart';
import '../../l10n/app_text.dart';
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

  /// The texts of [kind] in the app's language.
  static ApiKeyInfo of(ApiKind kind) => switch (kind) {
    ApiKind.spotify => spotify,
    ApiKind.listenBrainz => listenBrainz,
  };

  static ApiKeyInfo get spotify {
    final t = AppText.current;
    return ApiKeyInfo._(
      kind: ApiKind.spotify,
      title: t.apiSpotifyTitle,
      service: 'Spotify',
      purpose: t.apiSpotifyPurpose,
      effort: t.apiSpotifyEffort,
      url: 'https://developer.spotify.com/dashboard',
      urlLabel: t.apiSpotifyUrlLabel,
      steps: [
        (text: t.apiSpotifyStep1, copy: []),
        (text: t.apiSpotifyStep2, copy: []),
        (
          text: t.apiSpotifyStep3,
          copy: [
            (
              label: t.apiCopyDesktop,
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
          text: t.apiSpotifyStep4,
          copy: [
            (label: t.apiCopyPackage, value: AppInfo.androidPackage),
            (label: 'SHA-1', value: AppInfo.androidReleaseSha1),
          ],
        ),
        (text: t.apiSpotifyStep5, copy: []),
        (text: t.apiSpotifyStep6, copy: []),
      ],
      fieldLabel: 'Client ID',
      fieldHint: t.apiSpotifyFieldHint,
      missingWarning: null,
    );
  }

  static ApiKeyInfo get listenBrainz {
    final t = AppText.current;
    return ApiKeyInfo._(
      kind: ApiKind.listenBrainz,
      title: t.apiListenBrainzTitle,
      service: 'ListenBrainz',
      purpose: t.apiListenBrainzPurpose,
      effort: t.apiListenBrainzEffort,
      url: 'https://listenbrainz.org/settings/',
      urlLabel: t.apiListenBrainzUrlLabel,
      steps: [
        (text: t.apiListenBrainzStep1, copy: []),
        (text: t.apiListenBrainzStep2, copy: []),
        (text: t.apiListenBrainzStep3, copy: []),
      ],
      fieldLabel: 'User token',
      fieldHint: t.apiListenBrainzFieldHint,
      missingWarning: t.apiListenBrainzMissing,
    );
  }
}

/// Text for a key that could not be saved.
String apiKeyErrorText(Exception error) => switch (error) {
  ApiKeyException(:final message) => message,
  _ => describeError(error, fallback: AppText.current.apiKeySaveFailed),
};

/// The key with all but its last 4 characters hidden.
String maskKey(String key) =>
    key.length <= 4 ? '••••' : '${'•' * 8}${key.substring(key.length - 4)}';
