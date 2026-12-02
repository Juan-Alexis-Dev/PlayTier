import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/wikipedia/wikipedia_service.dart';

void main() {
  late List<http.Request> requests;

  /// Wikidata answer, and summaries by "<language>:<decoded title>".
  late Map<String, Object>? wikidata;
  late Map<String, Map<String, Object>> pages;

  WikipediaService service() => WikipediaService(
        MockClient((request) async {
          requests.add(request);
          Object? body;
          if (request.url.host == 'www.wikidata.org') {
            body = wikidata;
          } else {
            final language = request.url.host.split('.').first;
            // `path` is still encoded ("AC%2FDC"): decode it once here.
            final title =
                Uri.decodeComponent(request.url.path.split('/').last);
            body = pages['$language:$title'];
          }
          return body == null
              ? http.Response('', 404)
              : http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
        }),
      );

  Map<String, Object> page(
    String extract, {
    String description = '',
    String type = 'standard',
    String? url,
  }) =>
      {
        'type': type,
        'description': description,
        'extract': extract,
        if (url != null)
          'content_urls': {
            'desktop': {'page': url},
          },
      };

  setUp(() {
    requests = [];
    wikidata = {
      'entities': {
        'Q22151': {
          'sitelinks': {
            'enwiki': {'title': 'Muse (band)'},
            'eswiki': {'title': 'Muse (banda)'},
          },
        },
      },
    };
    pages = {
      'en:Muse_(band)': page(
        ' Muse are an English rock band. ',
        url: 'https://en.wikipedia.org/wiki/Muse_(band)',
      ),
      'es:Muse_(banda)': page('Muse es una banda británica.'),
    };
  });

  group('summaryForWikidata', () {
    test('English article first', () async {
      final summary = await service()
          .summaryForWikidata('https://www.wikidata.org/wiki/Q22151');

      expect(summary?.extract, 'Muse are an English rock band.');
      expect(summary?.url, 'https://en.wikipedia.org/wiki/Muse_(band)');
      final query = requests.first.url.queryParameters;
      expect(query['ids'], 'Q22151');
      expect(query['sitefilter'], 'enwiki|eswiki');
      expect(requests.last.headers['User-Agent'], WikipediaService.userAgent);
    });

    test('only a Spanish article: the Spanish one', () async {
      wikidata = {
        'entities': {
          'Q1': {
            'sitelinks': {
              'eswiki': {'title': 'Nasa Histoires'},
            },
          },
        },
      };
      pages['es:Nasa_Histoires'] =
          page('Nasa Histoires es una banda colombiana.');

      final summary = await service().summaryForWikidata('Q1');

      expect(summary?.extract, 'Nasa Histoires es una banda colombiana.');
      expect(summary?.url, 'https://es.wikipedia.org/wiki/Nasa_Histoires');
    });

    test('no article: null, no summary request', () async {
      wikidata = {
        'entities': {
          'Q22151': {'sitelinks': <String, Object>{}},
        },
      };
      expect(await service().summaryForWikidata('Q22151'), isNull);
      expect(requests, hasLength(1));
    });

    test('an invalid id makes no request', () async {
      expect(await service().summaryForWikidata('not-an-id'), isNull);
      expect(requests, isEmpty);
    });

    test('titles with "/" and accents stay one encoded segment', () async {
      wikidata = {
        'entities': {
          'Q1': {
            'sitelinks': {
              'enwiki': {'title': 'AC/DC Café'},
            },
          },
        },
      };
      await service().summaryForWikidata('Q1');
      expect(
        requests.last.url.toString(),
        'https://en.wikipedia.org/api/rest_v1/page/summary/AC%2FDC_Caf%C3%A9',
      );
    });
  });

  group('findArtistSummary (no Wikidata link)', () {
    test('Spanish article titled like the artist', () async {
      pages['es:Nasa_Histoires'] = page(
        'Nasa Histoires es una banda colombiana de pop alternativo. '
        'Se formó en 2016.',
      );

      final summary = await service().findArtistSummary('Nasa Histoires');

      expect(summary?.extract, startsWith('Nasa Histoires es una banda'));
      expect(summary?.url, 'https://es.wikipedia.org/wiki/Nasa_Histoires');
    });

    test('skips articles that are not about music', () async {
      pages['en:Muse'] = page(
        'In ancient Greek religion, the Muses are goddesses.',
        description: 'Greek goddesses',
      );

      final summary = await service().findArtistSummary('Muse');

      expect(summary?.extract, 'Muse are an English rock band.');
    });

    test('skips disambiguation pages', () async {
      pages['en:Muse'] = page(
        'Muse may refer to a band or a goddess.',
        type: 'disambiguation',
      );

      final summary = await service().findArtistSummary('Muse');

      expect(summary?.url, 'https://en.wikipedia.org/wiki/Muse_(band)');
    });

    test('the description is enough', () async {
      pages['en:Bad_Bunny'] = page(
        'Benito Antonio Martínez Ocasio, known as Bad Bunny, is Puerto Rican.',
        description: 'Puerto Rican rapper and singer (born 1994)',
      );

      expect(await service().findArtistSummary('Bad Bunny'), isNotNull);
    });

    test('nothing found: null', () async {
      expect(await service().findArtistSummary('Zzzz Nobody'), isNull);
      expect(await service().findArtistSummary('  '), isNull);
    });
  });
}