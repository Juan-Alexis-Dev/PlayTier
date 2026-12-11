import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/play_queue_repository.dart';
import 'package:playtier/data/repositories/playback_repository.dart';
import 'package:playtier/domain/models/play_queue.dart';
import 'package:playtier/domain/models/playback_exception.dart';
import 'package:playtier/domain/models/queue_item.dart';
import 'package:playtier/domain/models/result.dart';
import 'package:playtier/features/player/queue_view_model.dart';

class MockQueue extends Mock implements PlayQueueRepository {}

class MockPlayback extends Mock implements PlaybackRepository {}

QueueItem item(String id) => QueueItem(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artists: 'Muse',
  duration: const Duration(minutes: 3),
);

void main() {
  late MockQueue queue;
  late MockPlayback playback;
  late StreamController<PlayQueue> changes;
  late QueueViewModel vm;

  final round = PlayQueue(
    items: [item('A'), item('B'), item('C')],
    contextUri: 'spotify:playlist:pb',
  );

  setUp(() {
    queue = MockQueue();
    playback = MockPlayback();
    changes = StreamController<PlayQueue>.broadcast();
    when(() => queue.current).thenReturn(round);
    when(queue.watch).thenAnswer((_) => changes.stream);
    when(() => playback.jumpTo(any()))
        .thenAnswer((_) async => const Result.ok(null));
    vm = QueueViewModel(queue: queue, playback: playback)..init();
  });

  tearDown(() async {
    vm.dispose();
    await changes.close();
  });

  test('starts with the current queue and follows its changes', () async {
    expect(vm.queue.upNext.map((i) => i.id), ['B', 'C']);

    changes.add(round.copyWith(cursor: 1));
    await Future<void>.delayed(Duration.zero);

    expect(vm.queue.upNext.map((i) => i.id), ['C']);
  });

  test('playAt jumps to that index of the round', () async {
    expect(await vm.playAt(2), isNull);
    verify(() => playback.jumpTo(2)).called(1);
    expect(vm.jumping, isFalse);
  });

  test('a failed jump returns the playback message', () async {
    when(() => playback.jumpTo(any())).thenAnswer(
      (_) async =>
          const Result.error(PlaybackException(PlaybackErrorKind.noDevice)),
    );

    expect(await vm.playAt(1), contains('No active Spotify device'));
  });

  test('no jump when the list cannot jump or the position is lost', () async {
    changes.add(round.copyWith(canJump: false));
    await Future<void>.delayed(Duration.zero);
    expect(vm.canJump, isFalse);
    expect(await vm.playAt(1), isNull);

    changes.add(round.copyWith(lost: true));
    await Future<void>.delayed(Duration.zero);
    expect(vm.canJump, isFalse);

    verifyNever(() => playback.jumpTo(any()));
  });
}
