import 'dart:async';

/// Counts Spotify Web API requests per endpoint (NFR-9).
///
/// Used in debug builds to check the API budget (NFR-3) with real
/// numbers. Every request that reaches Spotify counts, including retries
/// after `401` and `429`, because they all use the quota.
///
/// Endpoints are grouped with ids replaced by `{id}`, e.g.
/// `GET /v1/playlists/{id}/items`.
class SpotifyRequestCounter {
  SpotifyRequestCounter({DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _startedAt = _now();
    _lastSummaryAt = _startedAt;
  }

  final DateTime Function() _now;
  late final DateTime _startedAt;
  late DateTime _lastSummaryAt;

  final Map<String, int> _counts = {};
  int _total = 0;
  int _rateLimited = 0;
  int _sinceLastSummary = 0;
  Timer? _timer;

  /// Path segments followed by an id in Spotify's URLs.
  static const _collections = {
    'albums',
    'artists',
    'audiobooks',
    'episodes',
    'playlists',
    'shows',
    'tracks',
    'users',
  };

  /// Requests per endpoint since the app started.
  Map<String, int> get counts => Map.unmodifiable(_counts);

  /// All requests since the app started.
  int get total => _total;

  /// Responses with status `429` since the app started.
  int get rateLimited => _rateLimited;

  /// Records one request that got [statusCode] from Spotify.
  void record(String method, Uri url, int statusCode) {
    final key = '${method.toUpperCase()} ${endpointOf(url)}';
    _counts[key] = (_counts[key] ?? 0) + 1;
    _total++;
    _sinceLastSummary++;
    if (statusCode == 429) _rateLimited++;
  }

  /// The path of [url] with ids replaced by `{id}` (no query).
  ///
  /// `/v1/playlists/37i9dQ/items` → `/v1/playlists/{id}/items`;
  /// `/v1/me/playlists` stays the same.
  static String endpointOf(Uri url) {
    final segments = url.pathSegments;
    final parts = <String>[];
    for (var i = 0; i < segments.length; i++) {
      final previous = i > 0 ? segments[i - 1] : null;
      parts.add(_collections.contains(previous) ? '{id}' : segments[i]);
    }
    return '/${parts.join('/')}';
  }

  /// A readable summary: totals, requests per minute and every endpoint,
  /// most used first. Starts a new "since last summary" interval.
  String summary() {
    final now = _now();
    final minutes = now.difference(_startedAt).inSeconds / 60;
    final interval = now.difference(_lastSummaryAt);
    final perMinute = minutes > 0 ? (_total / minutes) : 0;

    final entries = _counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });

    final buffer = StringBuffer()
      ..writeln(
        'Spotify requests: $_total in ${_minutes(minutes)} '
        '(${perMinute.toStringAsFixed(1)}/min), '
        '$_sinceLastSummary in the last ${_minutes(interval.inSeconds / 60)}'
        ', 429: $_rateLimited',
      );
    for (final e in entries) {
      buffer.writeln('  ${e.value.toString().padLeft(5)}  ${e.key}');
    }

    _lastSummaryAt = now;
    _sinceLastSummary = 0;
    return buffer.toString().trimRight();
  }

  /// Calls [log] with a [summary] every [every], only when there were new
  /// requests since the last one (no noise while idle).
  void startLogging(
    void Function(String message) log, {
    Duration every = const Duration(minutes: 5),
  }) {
    _timer?.cancel();
    _timer = Timer.periodic(every, (_) {
      if (_sinceLastSummary > 0) log(summary());
    });
  }

  void stopLogging() {
    _timer?.cancel();
    _timer = null;
  }

  static String _minutes(double minutes) =>
      minutes < 1 ? '${(minutes * 60).round()} s' : '${minutes.round()} min';
}
