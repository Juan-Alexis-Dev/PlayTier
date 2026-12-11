import 'dart:async';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'spotify_request_counter.dart';

/// HTTP client for the Spotify Web API.
///
/// - Adds `Authorization: Bearer <token>` to every request.
/// - On `401`, refreshes the token once and retries.
/// - On `429`, waits (`Retry-After` or exponential backoff) and retries up
///   to [maxRetries] times. If Spotify asks to wait longer than [maxWait]
///   (e.g. `QUOTA_EXCEEDED`), the `429` is returned right away instead of
///   leaving the UI spinning.
/// - Every request fails with a [TimeoutException] after [requestTimeout].
/// - With a [counter] (debug builds), every request that reaches Spotify
///   is counted, retries included (NFR-9).
///
/// Tokens come from callbacks (normally `AuthRepository`), so this class
/// does not depend on the repository layer.
class SpotifyHttpClient extends http.BaseClient {
  SpotifyHttpClient({
    required this._getAccessToken,
    required this._refreshAccessToken,
    http.Client? inner,
    this.maxRetries = 3,
    this.maxWait = const Duration(seconds: 10),
    this.requestTimeout = const Duration(seconds: 20),
    this.counter,
    Future<void> Function(Duration)? delay,
  }) : _inner = inner ?? http.Client(),
       _delay = delay ?? ((d) => Future<void>.delayed(d));

  final Future<String?> Function() _getAccessToken;
  final Future<String?> Function() _refreshAccessToken;
  final http.Client _inner;
  final Future<void> Function(Duration) _delay;

  /// Maximum retries after a `429` response.
  final int maxRetries;

  /// Longest `Retry-After` worth waiting for; longer ones return the `429`.
  final Duration maxWait;

  /// Longest wait for Spotify to start answering a request.
  final Duration requestTimeout;

  /// Counts requests per endpoint; null in release builds.
  final SpotifyRequestCounter? counter;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is! http.Request) {
      // Only simple requests can be copied for a retry.
      throw ArgumentError('SpotifyHttpClient only supports http.Request');
    }

    var token = await _getAccessToken();
    var refreshed = false;
    var retries = 0;

    while (true) {
      final response = await _inner
          .send(_copy(request, token))
          .timeout(requestTimeout);
      counter?.record(request.method, request.url, response.statusCode);

      if (response.statusCode == 401 && !refreshed) {
        refreshed = true;
        final newToken = await _refreshAccessToken();
        if (newToken == null) return response; // Session lost.
        await response.stream.drain<void>();
        token = newToken;
        continue;
      }

      if (response.statusCode == 429 && retries < maxRetries) {
        final wait = _retryAfter(response) ?? Duration(seconds: 1 << retries);
        if (wait > maxWait) return response; // Too long: let the caller fail.
        await response.stream.drain<void>();
        retries++;
        await _delay(wait);
        continue;
      }

      return response;
    }
  }

  @override
  void close() => _inner.close();

  static http.Request _copy(http.Request original, String? token) {
    final copy = http.Request(original.method, original.url)
      ..headers.addAll(original.headers)
      ..encoding = original.encoding
      ..bodyBytes = original.bodyBytes
      ..followRedirects = original.followRedirects
      ..maxRedirects = original.maxRedirects
      ..persistentConnection = original.persistentConnection;
    if (token != null) copy.headers['Authorization'] = 'Bearer $token';
    return copy;
  }

  static Duration? _retryAfter(http.StreamedResponse response) {
    final seconds = int.tryParse(response.headers['retry-after'] ?? '');
    return seconds == null ? null : Duration(seconds: max(seconds, 1));
  }
}
