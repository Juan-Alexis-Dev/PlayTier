import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'lrclib_api_exception.dart';

/// One LRCLIB lyrics record. Empty lyrics come as null.
typedef LrcLibRecord = ({
  String? syncedLyrics,
  String? plainLyrics,
  bool instrumental,
  Duration? duration,
});

/// LRCLIB API calls (lyrics, FR-13.5). Free, no API key, but a
/// descriptive User-Agent is required.
///
/// Thin wrapper: choosing between search results is done by
/// `LyricsRepository`.
class LrcLibService {
  LrcLibService(
    this._client, {
    this.requestTimeout = const Duration(seconds: 15),
  });

  final http.Client _client;

  /// Every call fails with a [TimeoutException] after this long.
  final Duration requestTimeout;

  static const _host = 'lrclib.net';
  static const userAgent =
      'PlayTier/0.7 ( https://github.com/Juan-Alexis-Dev/PlayTier )';

  /// Exact lookup by signature (`/api/get`). LRCLIB matches the duration
  /// within ±2 s. Returns null when there is no record (404).
  Future<LrcLibRecord?> get({
    required String track,
    required String artist,
    required String album,
    required Duration duration,
  }) async {
    final json = await _getJson('/api/get', {
      'track_name': track,
      'artist_name': artist,
      'album_name': album,
      'duration': '${duration.inSeconds}',
    });
    return json is Map<String, dynamic> ? _record(json) : null;
  }

  /// Search by track and artist (`/api/search`), used when [get] finds
  /// nothing (another album or a slightly different duration). Results
  /// keep LRCLIB's order.
  Future<List<LrcLibRecord>> search({
    required String track,
    required String artist,
  }) async {
    final json = await _getJson('/api/search', {
      'track_name': track,
      'artist_name': artist,
    });
    if (json is! List) return const [];
    return [
      for (final item in json)
        if (item is Map<String, dynamic>) _record(item),
    ];
  }

  /// Decoded body, or null for 404.
  Future<Object?> _getJson(String path, Map<String, String> query) async {
    final uri = Uri.https(_host, path, query);
    final response = await _client
        .get(uri, headers: {'User-Agent': userAgent})
        .timeout(requestTimeout);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw LrcLibApiException(response.statusCode, response.body);
    }
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw LrcLibApiException(response.statusCode, 'Invalid JSON');
    }
  }

  static LrcLibRecord _record(Map<String, dynamic> json) {
    final seconds = json['duration'];
    return (
      syncedLyrics: _text(json['syncedLyrics']),
      plainLyrics: _text(json['plainLyrics']),
      instrumental: json['instrumental'] == true,
      duration: seconds is num
          ? Duration(milliseconds: (seconds * 1000).round())
          : null,
    );
  }

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;
}
