import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Summary of a Wikipedia article.
typedef WikipediaSummary = ({String extract, String url});

/// Artist biographies for the About sheet (FR-14, v0.8; replaces
/// Last.fm), from English Wikipedia or, if there is no English article,
/// Spanish Wikipedia ([languages], in order).
///
/// 1. [summaryForWikidata]: the article of the Wikidata item MusicBrainz
///    links to the artist (exact).
/// 2. [findArtistSummary]: when MusicBrainz has no such link, an article
///    titled like the artist ("Nasa Histoires", "Muse (band)"…) that is
///    about music (not a disambiguation page, and its description or
///    first sentence names a band, singer…).
///
/// Errors and missing pages return null: the About sheet still shows the
/// local data.
class WikipediaService {
  WikipediaService(
    this._client, {
    this.languages = const ['en', 'es'],
    this.requestTimeout = const Duration(seconds: 15),
  });

  final http.Client _client;

  /// Wikipedia languages to try, in order.
  final List<String> languages;
  final Duration requestTimeout;

  static const userAgent =
      'PlayTier/0.8 ( https://github.com/Juan-Alexis-Dev/PlayTier )';

  /// Title suffixes Wikipedia uses for musicians, per language.
  static const _suffixes = {
    'en': ['', ' (band)', ' (singer)', ' (musician)', ' (rapper)'],
    'es': ['', ' (banda)', ' (cantante)', ' (músico)', ' (grupo musical)'],
  };

  /// Words that show an article is about a music artist (EN and ES).
  static final _musicWords = RegExp(
    r'\b(band|singer|songwriter|musician|rapper|group|duo|trio|dj|'
    r'composer|producer|orchestra|banda|cantante|cantautora?|músic[oa]|'
    r'grupo|dúo|rapera?|compositora?|productora?|orquesta|agrupación)\b',
    caseSensitive: false,
    unicode: true,
  );

  /// Summary of the Wikipedia article of a Wikidata item (`Q191352` or its
  /// URL), in the first of [languages] that has one, or null.
  Future<WikipediaSummary?> summaryForWikidata(String wikidata) async {
    final id = wikidata.split('/').last;
    if (!RegExp(r'^Q\d+$').hasMatch(id)) return null;

    final entities = await _getJson(
      Uri.https('www.wikidata.org', '/w/api.php', {
        'action': 'wbgetentities',
        'ids': id,
        'props': 'sitelinks',
        'sitefilter': [for (final l in languages) '${l}wiki'].join('|'),
        'format': 'json',
      }),
    );
    final sitelinks =
        ((entities?['entities'] as Map<String, dynamic>?)?[id]
            as Map<String, dynamic>?)?['sitelinks'];
    if (sitelinks is! Map<String, dynamic>) return null;

    for (final language in languages) {
      final title =
          (sitelinks['${language}wiki'] as Map<String, dynamic>?)?['title'];
      if (title is! String) continue;
      final page = await _summary(language, title);
      if (page != null) return (extract: page.extract, url: page.url);
    }
    return null;
  }

  /// Summary of an article titled like [artistName] that is about music,
  /// in the first of [languages] that has one, or null.
  Future<WikipediaSummary?> findArtistSummary(String artistName) async {
    final name = artistName.trim();
    if (name.isEmpty) return null;
    for (final language in languages) {
      for (final suffix in _suffixes[language] ?? const ['']) {
        final page = await _summary(language, '$name$suffix');
        if (page == null || page.type == 'disambiguation') continue;
        final firstSentence = page.extract.split(RegExp(r'(?<=\.)\s')).first;
        if (_musicWords.hasMatch(page.description) ||
            _musicWords.hasMatch(firstSentence)) {
          return (extract: page.extract, url: page.url);
        }
      }
    }
    return null;
  }

  /// REST summary of [title] in [language], or null when missing/empty.
  Future<({String extract, String url, String description, String type})?>
  _summary(String language, String title) async {
    // Uri.parse keeps the encoding: "AC/DC" must stay one segment (%2F).
    final encoded = Uri.encodeComponent(title.replaceAll(' ', '_'));
    final summary = await _getJson(
      Uri.parse(
        'https://$language.wikipedia.org/api/rest_v1/page/summary/$encoded',
      ),
    );
    final extract = summary?['extract'];
    if (extract is! String || extract.trim().isEmpty) return null;
    final page =
        ((summary?['content_urls'] as Map<String, dynamic>?)?['desktop']
            as Map<String, dynamic>?)?['page'];
    return (
      extract: extract.trim(),
      url: page is String
          ? page
          : 'https://$language.wikipedia.org/wiki/$encoded',
      description: (summary?['description'] as String?) ?? '',
      type: (summary?['type'] as String?) ?? 'standard',
    );
  }

  Future<Map<String, dynamic>?> _getJson(Uri uri) async {
    final response = await _client
        .get(uri, headers: {'User-Agent': userAgent})
        .timeout(requestTimeout);
    if (response.statusCode != 200) return null;
    try {
      // Always UTF-8 (a missing charset would make `body` use Latin-1).
      final json = jsonDecode(utf8.decode(response.bodyBytes));
      return json is Map<String, dynamic> ? json : null;
    } on FormatException {
      return null;
    }
  }
}
