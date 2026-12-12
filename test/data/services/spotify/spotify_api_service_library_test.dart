import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';

/// Liked Songs endpoints (FR-16.2, FR-16.3, FR-16.4).
void main() {
  ({SpotifyApiService api, List<http.Request> requests}) fake(
    String Function(http.Request request) body,
  ) {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return http.Response(body(request), 200);
    });
    return (api: SpotifyApiService(client), requests: requests);
  }

  Map<String, dynamic> saved(String id, String addedAt) => {
    'added_at': addedAt,
    'track': {
      'type': 'track',
      'id': id,
      'uri': 'spotify:track:$id',
      'name': 'Song $id',
      'duration_ms': 1000,
      'album': {'id': 'al', 'name': 'Album'},
      'artists': [
        {'id': 'a1', 'name': 'Artist'},
      ],
    },
  };

  test('summary: total and newest added_at in one call', () async {
    final f = fake(
      (_) => jsonEncode({
        'total': 812,
        'items': [saved('t1', '2026-12-10T08:00:00Z')],
      }),
    );

    final summary = await f.api.getSavedTracksSummary();

    expect(summary.total, 812);
    expect(summary.newestAddedAt, DateTime.utc(2026, 12, 10, 8));
    expect(f.requests.single.url.path, '/v1/me/tracks');
    expect(f.requests.single.url.queryParameters['limit'], '1');
  });

  test('an empty library has no newest date', () async {
    final f = fake((_) => jsonEncode({'total': 0, 'items': []}));
    final summary = await f.api.getSavedTracksSummary();
    expect(summary.total, 0);
    expect(summary.newestAddedAt, isNull);
  });

  test('saved tracks follow the pages, 50 at a time', () async {
    final f = fake((request) {
      final second = request.url.queryParameters['offset'] == '50';
      return jsonEncode({
        'items': [saved(second ? 't2' : 't1', '2026-12-10T08:00:00Z')],
        'next': second
            ? null
            : 'https://api.spotify.com/v1/me/tracks?offset=50&limit=50',
      });
    });

    final tracks = await f.api.getSavedTracks();

    expect(tracks.map((t) => t.id), ['t1', 't2']);
    expect(tracks.first.addedAt, DateTime.utc(2026, 12, 10, 8));
    expect(f.requests.first.url.queryParameters['limit'], '50');
  });

  test('save and remove use /me/library with URIs, 40 per request', () async {
    final f = fake((_) => '');
    final uris = [for (var i = 0; i < 45; i++) 'spotify:track:t$i'];

    await f.api.saveToLibrary(uris);
    await f.api.removeFromLibrary(uris.take(2).toList());

    expect([for (final r in f.requests) r.method], ['PUT', 'PUT', 'DELETE']);
    expect(f.requests.first.url.path, '/v1/me/library');
    expect(f.requests.first.url.queryParameters['uris']!.split(','), [
      ...uris.take(40),
    ]);
    expect(f.requests[1].url.queryParameters['uris']!.split(',').length, 5);
    expect(
      f.requests.last.url.queryParameters['uris'],
      'spotify:track:t0,spotify:track:t1',
    );
  });
}
