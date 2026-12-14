import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// The latest published release of a repository: its tag (e.g. `v2.0.0`)
/// and its page.
typedef LatestRelease = ({String tag, String url});

/// Thrown when GitHub answers with an error (rate limit, server error).
class GitHubApiException implements Exception {
  const GitHubApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'GitHubApiException($statusCode, $message)';
}

/// GitHub's public REST API, without a token (update check, FR-23).
/// Unauthenticated calls allow 60 requests per hour per IP; the app makes
/// at most one a day.
class GitHubReleaseService {
  GitHubReleaseService(
    this._client, {
    required this.repository,
    this.requestTimeout = const Duration(seconds: 15),
  });

  final http.Client _client;

  /// `owner/name`, e.g. `Juan-Alexis-Dev/PlayTier`.
  final String repository;

  final Duration requestTimeout;

  static const userAgent =
      'PlayTier ( https://github.com/Juan-Alexis-Dev/PlayTier )';

  /// The latest release (`/releases/latest`: no drafts, no pre-releases),
  /// or null when the repository has none (404).
  Future<LatestRelease?> latestRelease() async {
    final response = await _client
        .get(
          Uri.https('api.github.com', '/repos/$repository/releases/latest'),
          headers: const {
            'Accept': 'application/vnd.github+json',
            'User-Agent': userAgent,
          },
        )
        .timeout(requestTimeout);
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw GitHubApiException(response.statusCode, response.body);
    }
    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Unexpected release JSON');
    }
    final tag = json['tag_name'];
    final url = json['html_url'];
    if (tag is! String || url is! String) {
      throw const FormatException('Release without tag_name or html_url');
    }
    return (tag: tag, url: url);
  }
}
