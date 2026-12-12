import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../data/services/listenbrainz/listenbrainz_api_exception.dart';
import '../data/services/local/file_service_exception.dart';
import '../data/services/lrclib/lrclib_api_exception.dart';
import '../data/services/musicbrainz/musicbrainz_api_exception.dart';
import '../data/services/spotify/spotify_api_exception.dart';
import '../data/services/spotify/spotify_auth_exception.dart';
import '../domain/models/playback_exception.dart';
import '../domain/models/rate_limited_exception.dart';
import '../l10n/app_text.dart';
import '../data/repositories/liked_songs_access_exception.dart';

/// Common reasons why a request failed. Every screen explains them with
/// the same words (see [describeError]).
enum ErrorKind {
  /// No connection, DNS failure, TLS failure or a request that timed out.
  network,

  /// A service is limiting requests (HTTP 429, MusicBrainz 503).
  rateLimited,

  /// Spotify does not accept the session any more: log in again.
  sessionExpired,

  /// No Spotify device is open or active.
  noDevice,

  /// ListenBrainz refused `LISTENBRAINZ_TOKEN` (HTTP 401).
  listenBrainzToken,

  /// The session cannot read Liked Songs yet: log in again (FR-16.2).
  likedSongsAccess,

  /// Anything else: the screen uses its own message.
  other,
}

/// Why [error] happened, as far as the app can tell.
ErrorKind errorKindOf(Exception error) {
  if (rateLimitedService(error) != null) return ErrorKind.rateLimited;
  return switch (error) {
    SocketException() ||
    HttpException() ||
    HandshakeException() ||
    http.ClientException() ||
    TimeoutException() => ErrorKind.network,
    SpotifyApiException(statusCode: 401) ||
    SpotifyAuthException(isInvalidGrant: true) => ErrorKind.sessionExpired,
    PlaybackException(kind: PlaybackErrorKind.noDevice) => ErrorKind.noDevice,
    ListenBrainzApiException(statusCode: 401) => ErrorKind.listenBrainzToken,
    LikedSongsAccessException() => ErrorKind.likedSongsAccess,
    _ => ErrorKind.other,
  };
}

/// Name of the service that is limiting requests, or null when [error]
/// is not a rate limit.
String? rateLimitedService(Exception error) => switch (error) {
  RateLimitedException(:final service) => service,
  SpotifyApiException(statusCode: 429) => 'Spotify',
  ListenBrainzApiException(statusCode: 429) => 'ListenBrainz',
  MusicBrainzApiException(statusCode: 503) => 'MusicBrainz',
  LrcLibApiException(statusCode: 429) => 'LRCLIB',
  _ => null,
};

/// Text for a rate limit of [service].
String rateLimitedText(String service) =>
    AppText.current.errorRateLimited(service);

String get networkText => AppText.current.errorNetwork;

String get sessionExpiredText => AppText.current.errorSessionExpired;

String get listenBrainzTokenText => AppText.current.errorListenBrainzToken;

String get likedSongsAccessText => AppText.current.errorLikedSongsAccess;

/// Text for a file that could not be read or saved (`FileService`).
String fileErrorText(FileServiceException error) => switch (error.kind) {
  FileErrorKind.tooLarge => AppText.current.fileTooLarge,
  FileErrorKind.notText => AppText.current.fileNotText,
  FileErrorKind.io => AppText.current.fileIoError,
};

/// Message for the user. Known causes (no network, rate limit, expired
/// session, ListenBrainz token) get a shared text; anything else gets
/// [fallback], the screen's own message.
///
/// Playback errors have their own texts: use `playbackErrorMessage`.
String describeError(Exception error, {required String fallback}) {
  return switch (errorKindOf(error)) {
    ErrorKind.network => networkText,
    ErrorKind.rateLimited => rateLimitedText(rateLimitedService(error)!),
    ErrorKind.sessionExpired => sessionExpiredText,
    ErrorKind.listenBrainzToken => listenBrainzTokenText,
    ErrorKind.likedSongsAccess => likedSongsAccessText,
    ErrorKind.noDevice || ErrorKind.other => fallback,
  };
}
