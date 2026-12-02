import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/listenbrainz/listenbrainz_api_exception.dart';
import 'package:playtier/data/services/listenbrainz/listenbrainz_service.dart';

/// Records every request and answers with [body] and [status].
({ListenBrainzService api, List<http.Request> requests}) fakeApi(
  Object? body, {
  int status = 200,
  String token = 'tok123',
}) {
  final requests = <http.Request>[];
  final client = MockClient((request) async {
    requests.add(request);
    return http.Response(
      body is String ? body : jsonEncode(body),
      status,
    );
  });
  return (
    api: ListenBrainzService(client, token: token),
    requests: requests,
  );
}

void main() {
  test('top recordings of an artist', () async {
    final fake = fakeApi([
      {
        'recording_mbid': 'r1',
        'recording_name': 'Uprising',
        'artist_name': 'Muse',
        'total_listen_count': 10,
      },
      {'recording_mbid': 'r2'}, // No name: skipped.
    ]);

    final result = await fake.api.getTopRecordingsForArtist('a1');

    expect([for (final r in result) (r.name, r.artist)], [
      ('Uprising', 'Muse'),
    ]);
    final request = fake.requests.single;
    expect(request.url.path, '/1/popularity/top-recordings-for-artist/a1');
    expect(request.headers['User-Agent'], ListenBrainzService.userAgent);
    expect(request.headers['Authorization'], 'Token tok123');
  });

  test('the token is also sent on POST; none without a token', () async {
    final fake = fakeApi(<String, Object>{});
    await fake.api.getRecordingNames(['r1']);
    expect(fake.requests.single.headers['Authorization'], 'Token tok123');

    final anonymous = fakeApi(<Object>[], token: '');
    await anonymous.api.getTagRecordings('rock');
    expect(
      anonymous.requests.single.headers.containsKey('Authorization'),
      isFalse,
    );
  });

  test('tag recordings, most popular first', () async {
    final fake = fakeApi([
      {'recording_mbid': 'low', 'percent': 10.0},
      {'recording_mbid': 'high', 'percent': 90.5},
    ]);

    expect(await fake.api.getTagRecordings('rock', count: 20), [
      'high',
      'low',
    ]);
    final query = fake.requests.single.url.queryParameters;
    expect(query['tag'], 'rock');
    expect(query['count'], '20');
    expect(query['pop_begin'], '0');
    expect(query['pop_end'], '100');
  });

  test('artist radio: one list per artist, in order', () async {
    final fake = fakeApi({
      'seed': [
        {
          'recording_mbid': 'r0',
          'similar_artist_mbid': 'seed',
          'similar_artist_name': 'Muse',
          'total_listen_count': 1,
        },
      ],
      'b': [
        {
          'recording_mbid': 'r1',
          'similar_artist_mbid': 'b',
          'similar_artist_name': 'Placebo',
          'total_listen_count': 1,
        },
      ],
    });

    final radio = await fake.api.getArtistRadio(
      'seed',
      maxSimilarArtists: 5,
      recordingsPerArtist: 2,
    );

    expect(radio.keys, ['seed', 'b']);
    expect(radio['b']!.single.artistName, 'Placebo');
    final query = fake.requests.single.url.queryParameters;
    expect(query['mode'], 'easy');
    expect(query['max_similar_artists'], '5');
    expect(query['max_recordings_per_artist'], '2');
  });

  test('recording names keep the order of the ids', () async {
    final fake = fakeApi({
      'r2': {
        'recording': {'name': 'Two'},
        'artist': {'name': 'B'},
      },
      'r1': {
        'recording': {'name': 'One'},
        'artist': {'name': 'A'},
      },
    });

    final result = await fake.api.getRecordingNames(['r1', 'r2', 'r3']);

    expect([for (final r in result) r.name], ['One', 'Two']);
    final request = fake.requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, '/1/metadata/recording/');
    expect(jsonDecode(request.body), {
      'recording_mbids': ['r1', 'r2', 'r3'],
      'inc': 'artist',
    });
  });

  test('no ids: no request', () async {
    final fake = fakeApi(<Object>[]);
    expect(await fake.api.getRecordingNames([]), isEmpty);
    expect(fake.requests, isEmpty);
  });

  test('sitewide recordings and artists', () async {
    final fake = fakeApi({
      'payload': {
        'recordings': [
          {'track_name': 'Song', 'artist_name': 'Artist'},
        ],
        'artists': [
          {'artist_name': 'Artist'},
        ],
      },
    });

    expect(
      [for (final r in await fake.api.getSitewideRecordings()) r.name],
      ['Song'],
    );
    expect(await fake.api.getSitewideArtists(count: 5), ['Artist']);
    expect(fake.requests.last.url.queryParameters['range'], 'month');
  });

  test('204 (no stats yet) is an empty list', () async {
    final fake = fakeApi('', status: 204);
    expect(await fake.api.getSitewideArtists(), isEmpty);
  });

  test('errors throw ListenBrainzApiException with the status', () async {
    final fake = fakeApi({'error': 'slow down'}, status: 429);
    expect(
      fake.api.getTagRecordings('rock'),
      throwsA(
        isA<ListenBrainzApiException>()
            .having((e) => e.statusCode, 'statusCode', 429),
      ),
    );
  });
}