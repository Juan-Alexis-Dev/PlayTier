import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/services/spotify/spotify_request_counter.dart';

Uri api(String path) => Uri.parse('https://api.spotify.com$path');

void main() {
  group('endpointOf', () {
    test('replaces ids after collections with {id}', () {
      expect(
        SpotifyRequestCounter.endpointOf(api('/v1/playlists/37i9dQ/items')),
        '/v1/playlists/{id}/items',
      );
      expect(
        SpotifyRequestCounter.endpointOf(api('/v1/artists/0OdUWJ0sBjDrqHyg')),
        '/v1/artists/{id}',
      );
      expect(
        SpotifyRequestCounter.endpointOf(api('/v1/users/juan/playlists')),
        '/v1/users/{id}/playlists',
      );
    });

    test('keeps paths without ids and drops the query', () {
      expect(
        SpotifyRequestCounter.endpointOf(api('/v1/me/playlists')),
        '/v1/me/playlists',
      );
      expect(
        SpotifyRequestCounter.endpointOf(api('/v1/me/player/devices')),
        '/v1/me/player/devices',
      );
      expect(
        SpotifyRequestCounter.endpointOf(
          api('/v1/search?q=track%3A%22x%22&type=track&limit=5'),
        ),
        '/v1/search',
      );
    });
  });

  test('counts per method and endpoint, total and 429s', () {
    final counter = SpotifyRequestCounter()
      ..record('get', api('/v1/search?q=a'), 200)
      ..record('GET', api('/v1/search?q=b'), 429)
      ..record('POST', api('/v1/playlists/p1/items'), 201)
      ..record('GET', api('/v1/playlists/p2/items'), 200);

    expect(counter.counts, {
      'GET /v1/search': 2,
      'POST /v1/playlists/{id}/items': 1,
      'GET /v1/playlists/{id}/items': 1,
    });
    expect(counter.total, 4);
    expect(counter.rateLimited, 1);
  });

  test('summary lists endpoints most used first and the interval', () {
    var now = DateTime(2026, 11, 28, 20);
    final counter = SpotifyRequestCounter(now: () => now);
    for (var i = 0; i < 3; i++) {
      counter.record('GET', api('/v1/me/player'), 200);
    }
    counter.record('GET', api('/v1/search?q=a'), 200);

    now = now.add(const Duration(minutes: 2));
    final first = counter.summary().split('\n');

    expect(first.first, contains('Spotify requests: 4 in 2 min'));
    expect(first.first, contains('(2.0/min)'));
    expect(first.first, contains('4 in the last 2 min'));
    expect(first[1], endsWith('GET /v1/me/player'));
    expect(first[1], contains('3'));
    expect(first[2], endsWith('GET /v1/search'));

    // A new interval starts after each summary.
    now = now.add(const Duration(minutes: 3));
    counter.record('GET', api('/v1/me/player'), 200);
    final second = counter.summary().split('\n').first;
    expect(second, contains('Spotify requests: 5 in 5 min'));
    expect(second, contains('1 in the last 3 min'));
  });

  test('logs only when there were new requests', () async {
    final logs = <String>[];
    final counter = SpotifyRequestCounter()
      ..startLogging(logs.add, every: const Duration(milliseconds: 20));
    addTearDown(counter.stopLogging);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(logs, isEmpty); // Idle: nothing to say.

    counter.record('GET', api('/v1/me/player'), 200);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(logs, hasLength(1));
    expect(logs.single, contains('GET /v1/me/player'));
  });
}
