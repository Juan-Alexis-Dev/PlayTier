import '../domain/models/playback_exception.dart';
import 'error_message.dart';
import '../l10n/app_text.dart';

/// Text shown to the user when playback fails (FR-11.5). Shared by every
/// ViewModel that starts playback.
String playbackErrorMessage(Exception error) {
  if (error is! PlaybackException) {
    // No network, rate limit, expired session… or a generic message.
    return describeError(
      error,
      fallback: AppText.current.errorPlaybackFailed,
    );
  }
  final texts = AppText.current;
  return switch (error.kind) {
    PlaybackErrorKind.noDevice => texts.errorNoDevice,
    PlaybackErrorKind.spotifyAppUnavailable => texts.errorSpotifyAppUnavailable,
    // Spotify answers 403 for many reasons; only PREMIUM_REQUIRED means
    // the account is the problem.
    PlaybackErrorKind.rejected =>
      error.message.contains('PREMIUM_REQUIRED')
          ? texts.errorPremiumRequired
          : texts.errorPlaybackRejected,
  };
}
