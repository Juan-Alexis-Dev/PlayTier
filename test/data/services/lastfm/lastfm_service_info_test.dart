import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/lastfm/lastfm_service.dart';

/// Records every request and answers with [body].
({LastFmService api, List<http.Request> requests}) fakeApi(Object body) {
  final requests = <http.Request>[];
  final client = MockClient((request) async {
    requests.add(request);
    return http.Response(jsonEncode(body), 200);
  });
  return (api: LastFmService(client, apiKey: 'key123'), requests: requests);
}

const readMore =
    ' <a href="https://www.last.fm/music/Muse">Read more on Last.fm</a>';

void main() {
  group('getTrackInfo', () {
    test('sends method, artist, track and autocorrect', () async {
      final fake = fakeApi({'track': {'name': 'Uprising'}});
      await fake.api.getTrackInfo('Muse', 'Uprising');

      expect(fake.requests.single.url.queryParameters, {
        'method': 'track.getinfo',
        'artist': 'Muse',
        'track': 'Uprising',
        'autocorrect': '1',
        'api_key': 'key123',
        'format': 'json',
      });
    });

    test('parses summary as plain text, tags and url', () async {
      final fake = fakeApi({
        'track': {
          'name': 'Uprising',
          'url': 'https://www.last.fm/music/Muse/_/Uprising',
          'toptags': {
            'tag': [
              {'name': 'alternative rock', 'url': 'u'},
              {'name': 'rock', 'url': 'u'},
            ],
          },
          'wiki': {
            'summary': '<b>Uprising</b> is a song by Muse &amp; friends.'
                '$readMore',
          },
        },
      });

      final info = await fake.api.getTrackInfo('Muse', 'Uprising');
      expect(info?.summary, 'Uprising is a song by Muse & friends.');
      expect(info?.tags, ['alternative rock', 'rock']);
      expect(info?.url, 'https://www.last.fm/music/Muse/_/Uprising');
    });

    test('no wiki gives a null summary', () async {
      final fake = fakeApi({
        'track': {'name': 'Uprising', 'toptags': {'tag': []}},
      });
      final info = await fake.api.getTrackInfo('Muse', 'Uprising');
      expect(info, isNotNull);
      expect(info?.summary, isNull);
      expect(info?.tags, isEmpty);
    });

    test('unknown track (error 6) returns null', () async {
      final fake = fakeApi({'error': 6, 'message': 'Track not found'});
      expect(await fake.api.getTrackInfo('Muse', 'Nope'), isNull);
    });
  });

  group('getArtistInfo', () {
    test('sends method and artist', () async {
      final fake = fakeApi({'artist': {'name': 'Muse'}});
      await fake.api.getArtistInfo('Muse');

      expect(fake.requests.single.url.queryParameters, {
        'method': 'artist.getinfo',
        'artist': 'Muse',
        'autocorrect': '1',
        'api_key': 'key123',
        'format': 'json',
      });
    });

    test('parses bio, tags and url', () async {
      final fake = fakeApi({
        'artist': {
          'name': 'Muse',
          'url': 'https://www.last.fm/music/Muse',
          'tags': {
            'tag': {'name': 'rock', 'url': 'u'},
          },
          'bio': {'summary': 'Muse are an English rock band.$readMore'},
        },
      });

      final info = await fake.api.getArtistInfo('Muse');
      expect(info?.bio, 'Muse are an English rock band.');
      expect(info?.tags, ['rock']);
      expect(info?.url, 'https://www.last.fm/music/Muse');
    });

    test('a bio with only the "Read more" link is null', () async {
      final fake = fakeApi({
        'artist': {
          'name': 'Muse',
          'bio': {'summary': readMore},
        },
      });
      expect((await fake.api.getArtistInfo('Muse'))?.bio, isNull);
    });

    test('unknown artist (error 6) returns null', () async {
      final fake = fakeApi({'error': 6, 'message': 'Artist not found'});
      expect(await fake.api.getArtistInfo('Nope'), isNull);
    });
  });

  group('cleanLastFmText', () {
    test('removes tags, decodes entities and trims spaces', () {
      expect(
        cleanLastFmText('  Line &quot;one&quot;  \n\n\n\n  it&#39;s <i>two</i> '),
        'Line "one"\n\nit\'s two',
      );
    });

    test('empty text is null', () {
      expect(cleanLastFmText('   '), isNull);
    });
  });
}