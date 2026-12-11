import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/playback/connect_playback_service.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';

void main() {
  test(
    'the confirmation poll waits commandSettleDelay after a command',
    () async {
      final paths = <String>[];
      final client = MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        // Nothing playing (204): idle interval, no extra polls in the test.
        return http.Response('', 204);
      });
      final waits = <Duration>[];
      final settle = Completer<void>();
      final service = ConnectPlaybackService(
        SpotifyApiService(client),
        idleInterval: const Duration(minutes: 5),
        delay: (d) {
          waits.add(d);
          return settle.future;
        },
      );
      addTearDown(service.dispose);
      final sub = service.state.listen((_) {});
      addTearDown(sub.cancel);
      await Future<void>.delayed(Duration.zero);
      final pollsBefore = paths.where((p) => p == 'GET /v1/me/player').length;

      await service.seek(const Duration(minutes: 2));
      await Future<void>.delayed(Duration.zero);

      expect(waits, [ConnectPlaybackService.commandSettleDelay]);
      expect(paths.where((p) => p == 'GET /v1/me/player').length, pollsBefore);

      settle.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(
        paths.where((p) => p == 'GET /v1/me/player').length,
        pollsBefore + 1,
      );
    },
  );
}
