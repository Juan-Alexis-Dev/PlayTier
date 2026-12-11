import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'listenbrainz_api_exception.dart';

/// A recording with its MusicBrainz id, name and artist credit.
typedef LbRecording = ({String mbid, String name, String artist});

/// A recording id and the artist it was picked for (LB Radio).
typedef LbRadioRecording = ({
  String recordingMbid,
  String artistMbid,
  String artistName,
});

/// ListenBrainz API calls (Discover, v0.8; replaces Last.fm).
///
/// Needs a user [token] (free account): since 2026 ListenBrainz answers
/// 401 without one on these endpoints, because of scrapers. It is sent as
/// `Authorization: Token <token>`. ListenBrainz rate-limits per token and
/// answers 429 when exceeded.
class ListenBrainzService {
  /// [readToken] gives the current token on every request (Settings → API
  /// keys); without it, the fixed [token] is used.
  ListenBrainzService(
    this._client, {
    String token = '',
    String Function()? readToken,
    this.requestTimeout = const Duration(seconds: 20),
  }) : _readToken = readToken ?? (() => token);

  final http.Client _client;
  final String Function() _readToken;
  final Duration requestTimeout;

  /// ListenBrainz user token; empty = no Authorization header.
  String get token => _readToken();

  Map<String, String> get _headers => {
    'User-Agent': userAgent,
    if (token.isNotEmpty) 'Authorization': 'Token $token',
  };

  static const _baseUrl = 'https://api.listenbrainz.org/1';
  static const userAgent =
      'PlayTier/0.8 ( https://github.com/Juan-Alexis-Dev/PlayTier )';

  /// Most listened recordings of an artist
  /// (`/popularity/top-recordings-for-artist`).
  Future<List<LbRecording>> getTopRecordingsForArtist(String artistMbid) async {
    final json = await _get(
      '/popularity/top-recordings-for-artist/$artistMbid',
    );
    return [
      for (final item in _asList(json))
        if (item is Map<String, dynamic> &&
            item['recording_mbid'] is String &&
            item['recording_name'] is String &&
            item['artist_name'] is String)
          (
            mbid: item['recording_mbid'] as String,
            name: item['recording_name'] as String,
            artist: item['artist_name'] as String,
          ),
    ];
  }

  /// Recording ids with [tag] (`/lb-radio/tags`), popular ones first.
  Future<List<String>> getTagRecordings(String tag, {int count = 50}) async {
    final json = await _get('/lb-radio/tags', {
      'tag': tag,
      'pop_begin': '0',
      'pop_end': '100',
      'count': '$count',
    });
    final items =
        [
          for (final item in _asList(json))
            if (item is Map<String, dynamic> &&
                item['recording_mbid'] is String)
              item,
        ]..sort(
          (a, b) => _toDouble(b['percent']).compareTo(_toDouble(a['percent'])),
        );
    return [for (final item in items) item['recording_mbid'] as String];
  }

  /// Similar artists of [artistMbid] (the seed artist included) with up
  /// to [recordingsPerArtist] recordings each (`/lb-radio/artist`). The
  /// map keeps ListenBrainz's order.
  Future<Map<String, List<LbRadioRecording>>> getArtistRadio(
    String artistMbid, {
    int maxSimilarArtists = 10,
    int recordingsPerArtist = 1,
  }) async {
    final json = await _get('/lb-radio/artist/$artistMbid', {
      'mode': 'easy',
      'max_similar_artists': '$maxSimilarArtists',
      'max_recordings_per_artist': '$recordingsPerArtist',
      'pop_begin': '0',
      'pop_end': '100',
    });
    if (json is! Map<String, dynamic>) return const {};
    return {
      for (final MapEntry(:key, :value) in json.entries)
        key: [
          for (final item in _asList(value))
            if (item is Map<String, dynamic> &&
                item['recording_mbid'] is String &&
                item['similar_artist_name'] is String)
              (
                recordingMbid: item['recording_mbid'] as String,
                artistMbid: (item['similar_artist_mbid'] as String?) ?? key,
                artistName: item['similar_artist_name'] as String,
              ),
        ],
    };
  }

  /// Name and artist of each recording id (`POST /metadata/recording/`),
  /// in the order of [mbids]. Unknown ids are left out.
  Future<List<LbRecording>> getRecordingNames(List<String> mbids) async {
    if (mbids.isEmpty) return const [];
    final json = await _post('/metadata/recording/', {
      'recording_mbids': mbids,
      'inc': 'artist',
    });
    if (json is! Map<String, dynamic>) return const [];
    final result = <LbRecording>[];
    for (final mbid in mbids) {
      final entry = json[mbid];
      if (entry is! Map<String, dynamic>) continue;
      final name = (entry['recording'] as Map<String, dynamic>?)?['name'];
      final artist = (entry['artist'] as Map<String, dynamic>?)?['name'];
      if (name is String && artist is String) {
        result.add((mbid: mbid, name: name, artist: artist));
      }
    }
    return result;
  }

  /// Most listened recordings on ListenBrainz (`/stats/sitewide/recordings`).
  Future<List<({String name, String artist})>> getSitewideRecordings({
    int count = 50,
    String range = 'month',
  }) async {
    final json = await _get('/stats/sitewide/recordings', {
      'count': '$count',
      'range': range,
    });
    return [
      for (final item in _payloadList(json, 'recordings'))
        if (item['track_name'] is String && item['artist_name'] is String)
          (
            name: item['track_name'] as String,
            artist: item['artist_name'] as String,
          ),
    ];
  }

  /// Most listened artist names (`/stats/sitewide/artists`).
  Future<List<String>> getSitewideArtists({
    int count = 50,
    String range = 'month',
  }) async {
    final json = await _get('/stats/sitewide/artists', {
      'count': '$count',
      'range': range,
    });
    return [
      for (final item in _payloadList(json, 'artists'))
        if (item['artist_name'] is String) item['artist_name'] as String,
    ];
  }

  /// Whether ListenBrainz accepts [token] (`/validate-token`). Throws on
  /// network errors and unexpected answers.
  Future<bool> validateToken(String token) async {
    final response = await _client
        .get(
          Uri.parse('$_baseUrl/validate-token'),
          headers: {'User-Agent': userAgent, 'Authorization': 'Token $token'},
        )
        .timeout(requestTimeout);
    if (response.statusCode == 400 || response.statusCode == 401) {
      return false;
    }
    final json = _decode(response);
    return json is Map<String, dynamic> && json['valid'] == true;
  }

  Future<Object?> _get(String path, [Map<String, String>? params]) async {
    final uri = Uri.parse('$_baseUrl$path').replace(queryParameters: params);
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(requestTimeout);
    return _decode(response);
  }

  Future<Object?> _post(String path, Object body) async {
    final response = await _client
        .post(
          Uri.parse('$_baseUrl$path'),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body),
        )
        .timeout(requestTimeout);
    return _decode(response);
  }

  /// JSON body; null for 204 (no stats yet) and 404.
  static Object? _decode(http.Response response) {
    if (response.statusCode == 204 || response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw ListenBrainzApiException(response.statusCode, response.body);
    }
    try {
      // Always UTF-8 (a missing charset would make `body` use Latin-1).
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw ListenBrainzApiException(response.statusCode, 'Invalid JSON');
    }
  }

  static List<Map<String, dynamic>> _payloadList(Object? json, String key) {
    if (json is! Map<String, dynamic>) return const [];
    final payload = json['payload'];
    if (payload is! Map<String, dynamic>) return const [];
    return [
      for (final item in _asList(payload[key]))
        if (item is Map<String, dynamic>) item,
    ];
  }
}

List<Object?> _asList(Object? value) => value is List ? value : const [];

double _toDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
