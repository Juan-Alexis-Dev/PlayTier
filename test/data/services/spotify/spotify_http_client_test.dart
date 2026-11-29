import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/spotify/spotify_http_client.dart';
import 'package:playtier/data/services/spotify/spotify_request_counter.dart';

void main() {
  final uri = Uri.parse('https://api.spotify.com/v1/me');

  test('adds the bearer token', () async {
    String? auth;
    final client = SpotifyHttpClient(
      getAccessToken: () async => 'token1',
      refreshAccessToken: () async => null,
      inner: MockClient((request) async {
        auth = request.headers['Authorization'];
        return http.Response('{}', 200);
      }),
    );

    await client.get(uri);

    expect(auth, 'Bearer token1');
  });

  test('on 401 refreshes once and retries with the new token', () async {
    final tokensSent = <String?>[];
    var refreshCalls = 0;
    final client = SpotifyHttpClient(
      getAccessToken: () async => 'old',
      refreshAccessToken: () async {
        refreshCalls++;
        return 'new';
      },
      inner: MockClient((request) async {
        tokensSent.add(request.headers['Authorization']);
        return tokensSent.length == 1
            ? http.Response('', 401)
            : http.Response('{}', 200);
      }),
    );

    final response = await client.get(uri);

    expect(response.statusCode, 200);
    expect(refreshCalls, 1);
    expect(tokensSent, ['Bearer old', 'Bearer new']);
  });

  test('on 401 returns the response if refresh fails', () async {
    final client = SpotifyHttpClient(
      getAccessToken: () async => 'old',
      refreshAccessToken: () async => null,
      inner: MockClient((request) async => http.Response('', 401)),
    );

    final response = await client.get(uri);

    expect(response.statusCode, 401);
  });

  test('on 429 waits Retry-After and retries', () async {
    final waits = <Duration>[];
    var calls = 0;
    final client = SpotifyHttpClient(
      getAccessToken: () async => 't',
      refreshAccessToken: () async => null,
      delay: (d) async => waits.add(d),
      inner: MockClient((request) async {
        calls++;
        return calls == 1
            ? http.Response('', 429, headers: {'retry-after': '2'})
            : http.Response('{}', 200);
      }),
    );

    final response = await client.get(uri);

    expect(response.statusCode, 200);
    expect(waits, [const Duration(seconds: 2)]);
  });

  test('on 429 gives up after maxRetries', () async {
    var calls = 0;
    final client = SpotifyHttpClient(
      getAccessToken: () async => 't',
      refreshAccessToken: () async => null,
      maxRetries: 2,
      delay: (_) async {},
      inner: MockClient((request) async {
        calls++;
        return http.Response('', 429);
      }),
    );

    final response = await client.get(uri);

    expect(response.statusCode, 429);
    expect(calls, 3); // 1 try + 2 retries
  });

  test('on 429 with a long Retry-After returns it without waiting', () async {
    final waits = <Duration>[];
    var calls = 0;
    final client = SpotifyHttpClient(
      getAccessToken: () async => 't',
      refreshAccessToken: () async => null,
      delay: (d) async => waits.add(d),
      inner: MockClient((request) async {
        calls++;
        // QUOTA_EXCEEDED usually comes with a long Retry-After.
        return http.Response('', 429, headers: {'retry-after': '3600'});
      }),
    );

    final response = await client.get(uri);

    expect(response.statusCode, 429);
    expect(calls, 1);
    expect(waits, isEmpty);
  });

  test('a request that never answers times out', () async {
    final client = SpotifyHttpClient(
      getAccessToken: () async => 't',
      refreshAccessToken: () async => null,
      requestTimeout: const Duration(milliseconds: 50),
      inner: MockClient((request) => Completer<http.Response>().future),
    );

    expect(client.get(uri), throwsA(isA<TimeoutException>()));
  });

  test('counts every request that reaches Spotify, retries included',
      () async {
    final counter = SpotifyRequestCounter();
    var calls = 0;
    final client = SpotifyHttpClient(
      getAccessToken: () async => 'old',
      refreshAccessToken: () async => 'new',
      delay: (_) async {},
      counter: counter,
      inner: MockClient((request) async {
        calls++;
        return switch (calls) {
          1 => http.Response('', 401), // refresh, then retry
          2 => http.Response('', 429, headers: {'retry-after': '1'}),
          _ => http.Response('{}', 200),
        };
      }),
    );

    await client.get(Uri.parse('https://api.spotify.com/v1/playlists/p1'));

    expect(counter.total, 3);
    expect(counter.counts, {'GET /v1/playlists/{id}': 3});
    expect(counter.rateLimited, 1);
  });

  test('without a counter nothing is counted (release builds)', () async {
    final client = SpotifyHttpClient(
      getAccessToken: () async => 't',
      refreshAccessToken: () async => null,
      inner: MockClient((request) async => http.Response('{}', 200)),
    );

    await client.get(uri);

    expect(client.counter, isNull);
  });
}