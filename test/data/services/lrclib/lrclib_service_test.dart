import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/lrclib/lrclib_api_exception.dart';
import 'package:playtier/data/services/lrclib/lrclib_service.dart';

/// Records every request and answers with [body] and [status].
({LrcLibService api, List<http.Request> requests}) fakeApi(
  Object? body, {
  int status = 200,
}) {
  final requests = <http.Request>[];
  final client = MockClient((request) async {
    requests.add(request);
    return http.Response.bytes(
      utf8.encode(body is String ? body : jsonEncode(body)),
      status,
    );
  });
  return (api: LrcLibService(client), requests: requests);
}

Map<String, dynamic> record({
  String? synced = '[00:01.00]Hola',
  String? plain = 'Hola',
  bool instrumental = false,
  num? duration = 233.5,
}) => {
  'id': 1,
  'trackName': 'Song',
  'artistName': 'Artist',
  'syncedLyrics': synced,
  'plainLyrics': plain,
  'instrumental': instrumental,
  'duration': duration,
};

Future<LrcLibRecord?> getSong(LrcLibService api) => api.get(
  track: 'Canción',
  artist: 'Café Tacvba',
  album: 'Re',
  duration: const Duration(seconds: 233, milliseconds: 900),
);

void main() {
  group('get', () {
    test('sends signature, whole seconds and User-Agent', () async {
      final fake = fakeApi(record());
      await getSong(fake.api);

      final request = fake.requests.single;
      expect(request.url.host, 'lrclib.net');
      expect(request.url.path, '/api/get');
      expect(request.url.queryParameters, {
        'track_name': 'Canción',
        'artist_name': 'Café Tacvba',
        'album_name': 'Re',
        'duration': '233',
      });
      expect(request.headers['User-Agent'], LrcLibService.userAgent);
    });

    test('parses lyrics, instrumental and duration (UTF-8)', () async {
      final fake = fakeApi(
        record(synced: '[00:01.00]Corazón', plain: 'Corazón'),
      );
      final result = await getSong(fake.api);

      expect(result?.syncedLyrics, '[00:01.00]Corazón');
      expect(result?.plainLyrics, 'Corazón');
      expect(result?.instrumental, isFalse);
      expect(result?.duration, const Duration(milliseconds: 233500));
    });

    test('empty or missing lyrics become null', () async {
      final fake = fakeApi(record(synced: '', plain: null, instrumental: true));
      final result = await getSong(fake.api);

      expect(result?.syncedLyrics, isNull);
      expect(result?.plainLyrics, isNull);
      expect(result?.instrumental, isTrue);
    });

    test('404 returns null', () async {
      final fake = fakeApi({'code': 404, 'name': 'TrackNotFound'}, status: 404);
      expect(await getSong(fake.api), isNull);
    });

    test('other errors throw LrcLibApiException', () async {
      final fake = fakeApi('Internal error', status: 500);
      await expectLater(
        getSong(fake.api),
        throwsA(
          isA<LrcLibApiException>().having(
            (e) => e.statusCode,
            'statusCode',
            500,
          ),
        ),
      );
    });

    test('times out', () async {
      final client = MockClient((_) => Completer<http.Response>().future);
      final api = LrcLibService(
        client,
        requestTimeout: const Duration(milliseconds: 10),
      );
      await expectLater(getSong(api), throwsA(isA<TimeoutException>()));
    });
  });

  group('search', () {
    test('sends track and artist', () async {
      final fake = fakeApi([]);
      await fake.api.search(track: 'Song', artist: 'Artist');

      final request = fake.requests.single;
      expect(request.url.path, '/api/search');
      expect(request.url.queryParameters, {
        'track_name': 'Song',
        'artist_name': 'Artist',
      });
    });

    test('parses every result in order', () async {
      final fake = fakeApi([
        record(synced: null, plain: 'first', duration: 200),
        record(plain: 'second', duration: null),
      ]);
      final results = await fake.api.search(track: 'Song', artist: 'Artist');

      expect(results.length, 2);
      expect(results[0].plainLyrics, 'first');
      expect(results[0].syncedLyrics, isNull);
      expect(results[0].duration, const Duration(seconds: 200));
      expect(results[1].plainLyrics, 'second');
      expect(results[1].duration, isNull);
    });

    test('no results is an empty list', () async {
      final fake = fakeApi([]);
      expect(await fake.api.search(track: 'x', artist: 'y'), isEmpty);
    });
  });
}
