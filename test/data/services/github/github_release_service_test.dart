import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/github/github_release_service.dart';

/// `GET /repos/{repo}/releases/latest` (FR-23).
void main() {
  GitHubReleaseService service(http.Response Function(http.Request) answer) =>
      GitHubReleaseService(
        MockClient((request) async => answer(request)),
        repository: 'Juan-Alexis-Dev/PlayTier',
      );

  test('reads the tag and the page of the latest release', () async {
    late http.Request sent;
    final release = await service((request) {
      sent = request;
      return http.Response(
        '{"tag_name":"v2.0.0","html_url":"https://github.com/x/releases/v2"}',
        200,
      );
    }).latestRelease();

    expect(release?.tag, 'v2.0.0');
    expect(release?.url, 'https://github.com/x/releases/v2');
    expect(sent.url.path, '/repos/Juan-Alexis-Dev/PlayTier/releases/latest');
    expect(sent.headers['User-Agent'], contains('PlayTier'));
  });

  test('no release yet: null', () async {
    final release = await service(
      (_) => http.Response('{"message":"Not Found"}', 404),
    ).latestRelease();

    expect(release, isNull);
  });

  test('an error (e.g. rate limit) throws', () {
    expect(
      service((_) => http.Response('limit', 403)).latestRelease(),
      throwsA(isA<GitHubApiException>()),
    );
  });
}
