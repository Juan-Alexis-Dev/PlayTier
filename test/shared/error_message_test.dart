import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:playtier/data/services/listenbrainz/listenbrainz_api_exception.dart';
import 'package:playtier/data/services/lrclib/lrclib_api_exception.dart';
import 'package:playtier/data/services/musicbrainz/musicbrainz_api_exception.dart';
import 'package:playtier/data/services/spotify/spotify_api_exception.dart';
import 'package:playtier/data/services/spotify/spotify_auth_exception.dart';
import 'package:playtier/domain/models/playback_exception.dart';
import 'package:playtier/domain/models/rate_limited_exception.dart';
import 'package:playtier/shared/error_message.dart';
import 'package:playtier/shared/playback_error_message.dart';

void main() {
  const fallback = 'Screen message.';

  group('errorKindOf', () {
    test('no connection, TLS and timeouts are network errors', () {
      for (final error in <Exception>[
        const SocketException('Failed host lookup'),
        http.ClientException('Connection closed'),
        TimeoutException('20 s'),
        const HttpException('Connection reset'),
      ]) {
        expect(errorKindOf(error), ErrorKind.network, reason: '$error');
      }
    });

    test('429 of each service, MusicBrainz 503 and RateLimitedException', () {
      expect(rateLimitedService(const SpotifyApiException(429, '')), 'Spotify');
      expect(
        rateLimitedService(const ListenBrainzApiException(429, '')),
        'ListenBrainz',
      );
      expect(
        rateLimitedService(const MusicBrainzApiException(503, '')),
        'MusicBrainz',
      );
      expect(rateLimitedService(const LrcLibApiException(429, '')), 'LRCLIB');
      expect(
        rateLimitedService(const RateLimitedException('ListenBrainz')),
        'ListenBrainz',
      );
      expect(
        errorKindOf(const SpotifyApiException(429, '')),
        ErrorKind.rateLimited,
      );
      expect(rateLimitedService(const SpotifyApiException(500, '')), isNull);
    });

    test('Spotify 401 and invalid_grant mean the session expired', () {
      expect(
        errorKindOf(const SpotifyApiException(401, '')),
        ErrorKind.sessionExpired,
      );
      expect(
        errorKindOf(const SpotifyAuthException('x', code: 'invalid_grant')),
        ErrorKind.sessionExpired,
      );
      expect(errorKindOf(const SpotifyAuthException('x')), ErrorKind.other);
    });

    test('ListenBrainz 401 is an invalid token', () {
      expect(
        errorKindOf(const ListenBrainzApiException(401, '')),
        ErrorKind.listenBrainzToken,
      );
    });

    test('no active device', () {
      expect(
        errorKindOf(const PlaybackException(PlaybackErrorKind.noDevice)),
        ErrorKind.noDevice,
      );
    });

    test('anything else is other', () {
      expect(errorKindOf(Exception('boom')), ErrorKind.other);
      expect(errorKindOf(const SpotifyApiException(500, '')), ErrorKind.other);
    });
  });

  group('describeError', () {
    test('known causes get the shared text', () {
      expect(
        describeError(const SocketException('x'), fallback: fallback),
        networkText,
      );
      expect(
        describeError(
          const MusicBrainzApiException(503, ''),
          fallback: fallback,
        ),
        rateLimitedText('MusicBrainz'),
      );
      expect(
        describeError(const SpotifyApiException(401, ''), fallback: fallback),
        sessionExpiredText,
      );
      expect(
        describeError(
          const ListenBrainzApiException(401, ''),
          fallback: fallback,
        ),
        listenBrainzTokenText,
      );
    });

    test('the rate-limit text names the service and says to wait', () {
      final text = describeError(
        const SpotifyApiException(429, ''),
        fallback: fallback,
      );
      expect(text, contains('Spotify'));
      expect(text, contains('Wait a few minutes'));
    });

    test('unknown errors use the screen fallback', () {
      expect(describeError(Exception('boom'), fallback: fallback), fallback);
    });
  });

  group('playbackErrorMessage', () {
    test('keeps the playback texts', () {
      expect(
        playbackErrorMessage(
          const PlaybackException(PlaybackErrorKind.noDevice),
        ),
        contains('No active Spotify device'),
      );
    });

    test('other errors: shared text or "Could not start playback."', () {
      expect(playbackErrorMessage(const SocketException('x')), networkText);
      expect(
        playbackErrorMessage(Exception('boom')),
        'Could not start playback.',
      );
    });
  });
}
