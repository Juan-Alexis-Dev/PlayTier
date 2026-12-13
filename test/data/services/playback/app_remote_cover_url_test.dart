import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/data/services/playback/app_remote_playback_service.dart';

/// The App Remote gives an image URI, not a URL: Home, Now Playing and the
/// Android widget need the URL.
void main() {
  test('a Spotify image URI becomes its i.scdn.co URL', () {
    expect(
      AppRemotePlaybackService.coverUrlOf('spotify:image:ab67616d0000b273'),
      'https://i.scdn.co/image/ab67616d0000b273',
    );
  });

  test('anything else has no cover', () {
    expect(AppRemotePlaybackService.coverUrlOf(null), isNull);
    expect(AppRemotePlaybackService.coverUrlOf(''), isNull);
    expect(AppRemotePlaybackService.coverUrlOf('spotify:image:'), isNull);
    expect(AppRemotePlaybackService.coverUrlOf('https://x/y.jpg'), isNull);
  });
}
