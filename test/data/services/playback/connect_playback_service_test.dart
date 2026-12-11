import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playtier/data/services/playback/connect_playback_service.dart';
import 'package:playtier/data/services/spotify/dto/spotify_player_dto.dart';
import 'package:playtier/data/services/spotify/spotify_api_service.dart';
import 'package:playtier/domain/models/playback_device.dart';
import 'package:playtier/domain/models/playback_exception.dart';
import 'package:playtier/domain/models/playback_state.dart';

Map<String, dynamic> device(
  String id, {
  String type = 'Computer',
  bool active = false,
  bool restricted = false,
}) => {
  'id': id,
  'name': 'Device $id',
  'type': type,
  'is_active': active,
  'is_restricted': restricted,
};

/// Fake Web API: answers `/devices` with [devices], records every request.
class FakeSpotify {
  FakeSpotify(this.devices, {this.playStatus = 204});

  final List<Map<String, dynamic>> devices;
  final int playStatus;
  final requests = <http.Request>[];

  late final client = MockClient((request) async {
    requests.add(request);
    final path = request.url.path;
    if (path.endsWith('/me/player/devices')) {
      return http.Response(jsonEncode({'devices': devices}), 200);
    }
    if (path.endsWith('/me/player')) return http.Response('', 204);
    if (path.endsWith('/me/player/play')) {
      return http.Response(playStatus == 204 ? '' : '{"error":{}}', playStatus);
    }
    return http.Response('', 204);
  });

  ConnectPlaybackService service() =>
      ConnectPlaybackService(SpotifyApiService(client), delay: (_) async {});

  http.Request get play =>
      requests.firstWhere((r) => r.url.path.endsWith('/me/player/play'));
}

void main() {
  group('playContext', () {
    test(
      'plays on the active device with offset, then turns shuffle off',
      () async {
        final fake = FakeSpotify([
          device('pc'),
          device('phone', type: 'Smartphone', active: true),
        ]);
        await fake.service().playContext('spotify:playlist:p1', startIndex: 3);

        expect(fake.play.method, 'PUT');
        expect(fake.play.url.queryParameters['device_id'], 'phone');
        expect(jsonDecode(fake.play.body), {
          'context_uri': 'spotify:playlist:p1',
          'offset': {'position': 3},
        });

        final shuffle = fake.requests.firstWhere(
          (r) => r.url.path.endsWith('/me/player/shuffle'),
        );
        expect(shuffle.url.queryParameters['state'], 'false');
        expect(shuffle.url.queryParameters['device_id'], 'phone');
      },
    );

    test('without an active device, prefers a computer', () async {
      final fake = FakeSpotify([
        device('speaker', type: 'Speaker'),
        device('pc'),
      ]);
      await fake.service().playContext('spotify:playlist:p1');
      expect(fake.play.url.queryParameters['device_id'], 'pc');
    });

    test('skips restricted devices', () async {
      final fake = FakeSpotify([
        device('locked', active: true, restricted: true),
        device('speaker', type: 'Speaker'),
      ]);
      await fake.service().playContext('spotify:playlist:p1');
      expect(fake.play.url.queryParameters['device_id'], 'speaker');
    });

    test('throws noDevice when Spotify is not open anywhere', () async {
      final fake = FakeSpotify([]);
      await expectLater(
        fake.service().playContext('spotify:playlist:p1'),
        throwsA(
          isA<PlaybackException>().having(
            (e) => e.kind,
            'kind',
            PlaybackErrorKind.noDevice,
          ),
        ),
      );
    });

    test('maps a Web API error to rejected', () async {
      final fake = FakeSpotify([device('pc')], playStatus: 403);
      await expectLater(
        fake.service().playContext('spotify:playlist:p1'),
        throwsA(
          isA<PlaybackException>().having(
            (e) => e.kind,
            'kind',
            PlaybackErrorKind.rejected,
          ),
        ),
      );
    });
  });

  test('simple commands call the right endpoints', () async {
    final fake = FakeSpotify([]);
    final service = fake.service();
    await service.pause();
    await service.next();
    await service.seek(const Duration(seconds: 42));
    await service.setRepeat(RepeatMode.context);

    final calls = [
      for (final r in fake.requests)
        '${r.method} ${r.url.path.split('/').last}',
    ];
    expect(calls, ['PUT pause', 'POST next', 'PUT seek', 'PUT repeat']);
    expect(fake.requests[2].url.queryParameters['position_ms'], '42000');
    expect(fake.requests[3].url.queryParameters['state'], 'context');
  });

  test('addToQueue posts the track uri, without a confirmation poll', () async {
    final fake = FakeSpotify([]);
    final service = fake.service();

    await service.addToQueue('spotify:track:abc');

    expect(fake.requests, hasLength(1));
    final request = fake.requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, endsWith('/me/player/queue'));
    expect(request.url.queryParameters['uri'], 'spotify:track:abc');
  });

  test('addToQueue without an active device throws noDevice', () async {
    final client = MockClient((_) async => http.Response('{"error":{}}', 404));
    final service = ConnectPlaybackService(
      SpotifyApiService(client),
      delay: (_) async {},
    );

    await expectLater(
      service.addToQueue('spotify:track:abc'),
      throwsA(
        isA<PlaybackException>().having(
          (e) => e.kind,
          'kind',
          PlaybackErrorKind.noDevice,
        ),
      ),
    );
  });

  group('toState', () {
    final now = DateTime(2026, 1, 1);

    test('null player or no track gives null', () {
      expect(ConnectPlaybackService.toState(null, now), isNull);
      final noTrack = SpotifyPlayerDto.fromJson({
        'is_playing': true,
        'item': null,
      });
      expect(ConnectPlaybackService.toState(noTrack, now), isNull);
    });

    test('maps the Web API player', () {
      final player = SpotifyPlayerDto.fromJson({
        'is_playing': true,
        'progress_ms': 61000,
        'shuffle_state': false,
        'repeat_state': 'track',
        'device': device('pc', active: true),
        'context': {'uri': 'spotify:playlist:p1'},
        'item': {
          'type': 'track',
          'uri': 'spotify:track:t1',
          'name': 'Song',
          'duration_ms': 200000,
          'artists': [
            {'name': 'A'},
            {'name': 'B'},
          ],
          'album': {
            'name': 'Album',
            'images': [
              {'url': 'https://img/1'},
            ],
          },
        },
      });
      final state = ConnectPlaybackService.toState(player, now)!;
      expect(state.trackId, 't1');
      expect(state.artistNames, ['A', 'B']);
      expect(state.position, const Duration(seconds: 61));
      expect(state.repeatMode, RepeatMode.track);
      expect(state.contextUri, 'spotify:playlist:p1');
      expect(state.deviceName, 'Device pc');
      expect(state.coverUrl, 'https://img/1');
      expect(state.updatedAt, now);
    });
  });

  group('devices', () {
    test('getDevices lists only controllable devices', () async {
      final fake = FakeSpotify([
        device('pc', active: true),
        device('phone', type: 'Smartphone'),
        device('tv', type: 'TV', restricted: true),
        {...device('x'), 'id': null},
      ]);

      final devices = await fake.service().getDevices();

      expect(devices, const [
        PlaybackDevice(
          id: 'pc',
          name: 'Device pc',
          type: 'Computer',
          isActive: true,
        ),
        PlaybackDevice(id: 'phone', name: 'Device phone', type: 'Smartphone'),
      ]);
    });

    test('transferTo moves playback and keeps it playing', () async {
      final fake = FakeSpotify([device('pc')]);

      await fake.service().transferTo('pc');

      final transfer = fake.requests.firstWhere(
        (r) => r.method == 'PUT' && r.url.path.endsWith('/me/player'),
      );
      expect(jsonDecode(transfer.body), {
        'device_ids': ['pc'],
        'play': true,
      });
    });
  });

  group('nextPollDelay (adaptive polling)', () {
    final now = DateTime(2026, 11, 28, 22);
    const playing = Duration(seconds: 10);
    const idle = Duration(seconds: 30);

    PlaybackState state({
      required bool isPlaying,
      Duration position = const Duration(minutes: 1),
      Duration duration = const Duration(minutes: 4),
    }) => PlaybackState(
      trackUri: 'spotify:track:t1',
      trackName: 'Song',
      artistNames: const ['Muse'],
      albumName: 'Album',
      duration: duration,
      position: position,
      isPlaying: isPlaying,
      updatedAt: now,
    );

    Duration delay(PlaybackState? s) => ConnectPlaybackService.nextPollDelay(
      s,
      now,
      playing: playing,
      idle: idle,
    );

    test('nothing playing or paused waits the idle interval', () {
      expect(delay(null), idle);
      expect(delay(state(isPlaying: false)), idle);
    });

    test('playing in the middle of a track waits the playing interval', () {
      expect(delay(state(isPlaying: true)), playing);
    });

    test('near the end, polls right after the track should end', () {
      final s = state(
        isPlaying: true,
        position: const Duration(minutes: 3, seconds: 56),
      );
      // 4 s left + 1 s margin.
      expect(delay(s), const Duration(seconds: 5));
    });

    test('at the end, never less than one second', () {
      final s = state(isPlaying: true, position: const Duration(minutes: 4));
      expect(delay(s), ConnectPlaybackService.minDelay);
    });

    test('unknown duration keeps the playing interval', () {
      final s = state(isPlaying: true, duration: Duration.zero);
      expect(delay(s), playing);
    });
  });

  group('polling', () {
    late FakeSpotify fake;
    late ConnectPlaybackService service;

    int polls() =>
        fake.requests.where((r) => r.url.path.endsWith('/me/player')).length;

    Future<void> wait(int ms) =>
        Future<void>.delayed(Duration(milliseconds: ms));

    setUp(() {
      fake = FakeSpotify([device('pc', active: true)]);
      // Nothing playing (204) → the idle interval is used.
      service = ConnectPlaybackService(
        SpotifyApiService(fake.client),
        playingInterval: const Duration(milliseconds: 20),
        idleInterval: const Duration(milliseconds: 20),
        delay: (_) async {},
      );
    });
    tearDown(() => service.dispose());

    test('polls only while someone listens', () async {
      final sub = service.state.listen((_) {});
      await wait(70);
      expect(polls(), greaterThanOrEqualTo(3));

      await sub.cancel();
      final afterCancel = polls();
      await wait(70);
      expect(polls(), afterCancel);
    });

    test('stops in the background and polls at once when back', () async {
      final sub = service.state.listen((_) {});
      addTearDown(sub.cancel);
      await wait(30);

      service.setWindowState(WindowState.hidden);
      await wait(10); // let an in-flight poll finish
      final inBackground = polls();
      await wait(70);
      expect(polls(), inBackground);

      service.setWindowState(WindowState.focused);
      await wait(5);
      expect(polls(), inBackground + 1);
    });

    test('without the focus polls at the unfocused interval', () async {
      final slow = ConnectPlaybackService(
        SpotifyApiService(fake.client),
        playingInterval: const Duration(milliseconds: 20),
        idleInterval: const Duration(milliseconds: 20),
        unfocusedInterval: const Duration(seconds: 30),
        delay: (_) async {},
      );
      addTearDown(slow.dispose);
      final sub = slow.state.listen((_) {});
      addTearDown(sub.cancel);
      await wait(10);

      slow.setWindowState(WindowState.unfocused);
      await wait(10);
      final unfocused = polls();
      await wait(70); // would be ~3 polls with the focus
      expect(polls(), unfocused);

      slow.setWindowState(WindowState.focused);
      await wait(5);
      expect(polls(), unfocused + 1); // back: polls right away
    });

    test('a command polls right away and keeps a single schedule', () async {
      final slow = ConnectPlaybackService(
        SpotifyApiService(fake.client),
        playingInterval: const Duration(seconds: 30),
        idleInterval: const Duration(seconds: 30),
        delay: (_) async {},
      );
      addTearDown(slow.dispose);
      final sub = slow.state.listen((_) {});
      addTearDown(sub.cancel);
      await wait(10);
      expect(polls(), 1); // first poll on listen

      await slow.pause();
      await wait(10);
      expect(polls(), 2); // poll after the command, not every 30 s
    });
  });
}
