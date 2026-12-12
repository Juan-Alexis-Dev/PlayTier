import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/play_queue_codec.dart';
import 'package:playtier/domain/models/play_queue.dart';
import 'package:playtier/domain/models/queue_item.dart';

const a = QueueItem(
  id: 'a',
  uri: 'spotify:track:a',
  name: 'Uprising',
  artists: 'Muse',
  duration: Duration(minutes: 5),
  coverUrl: 'https://img/a',
);
const b = QueueItem(
  id: 'b',
  uri: 'spotify:track:b',
  name: 'Song 2',
  artists: '',
  duration: Duration(minutes: 2),
);

void main() {
  test('a smart shuffle suggestion stays marked (FR-19.3)', () {
    final suggested = b.copyWith(suggested: true, artists: 'Someone');
    final queue = PlayQueue(items: [a, suggested], contextUri: 'spotify:p');

    final decoded = PlayQueueCodec.decode(PlayQueueCodec.encode(queue))!;

    expect(decoded.items, [a, suggested]);
    expect(decoded.items.first.suggested, isFalse);
  });

  test('round, context and name survive a save', () {
    const queue = PlayQueue(
      items: [a, b, a],
      cursor: 2,
      queued: [b],
      contextUri: 'spotify:playlist:p1',
      name: 'Rock',
    );

    final decoded = PlayQueueCodec.decode(PlayQueueCodec.encode(queue))!;

    expect(decoded.items, [a, b, a]);
    expect(decoded.contextUri, 'spotify:playlist:p1');
    expect(decoded.name, 'Rock');
    // Saved apart (cursor) or not at all (queued).
    expect(decoded.cursor, 0);
    expect(decoded.queued, isEmpty);
  });

  test('canJump survives a save; old saves without it can jump', () {
    final saved = PlayQueueCodec.encode(
      const PlayQueue(items: [a], canJump: false),
    );
    expect(PlayQueueCodec.decode(saved)!.canJump, isFalse);
    expect(
      PlayQueueCodec.decode('{"version": 1, "items": []}')!.canJump,
      isTrue,
    );
  });

  test('without context or name', () {
    final decoded = PlayQueueCodec.decode(
      PlayQueueCodec.encode(const PlayQueue(items: [b])),
    )!;

    expect(decoded.items, [b]);
    expect(decoded.contextUri, isNull);
    expect(decoded.name, isNull);
  });

  test('broken text, another version or no items: null', () {
    expect(PlayQueueCodec.decode('not json'), isNull);
    expect(PlayQueueCodec.decode('[]'), isNull);
    expect(PlayQueueCodec.decode('{"version": 99, "items": []}'), isNull);
    expect(PlayQueueCodec.decode('{"version": 1}'), isNull);
  });

  test('"Add to queue" tracks are saved apart', () {
    expect(
      PlayQueueCodec.decodeQueued(PlayQueueCodec.encodeQueued(const [b, a])),
      [b, a],
    );
    expect(PlayQueueCodec.decodeQueued(PlayQueueCodec.encodeQueued([])), []);
    expect(PlayQueueCodec.decodeQueued('broken'), isEmpty);
    expect(PlayQueueCodec.decodeQueued('{"version": 99, "items": []}'), []);
  });

  test('broken items are skipped, the rest is kept', () {
    final decoded = PlayQueueCodec.decode(
      '{"version": 1, "contextUri": 7, "items": ['
      '{"id": "a", "uri": "spotify:track:a", "name": "Uprising", '
      '"durationMs": "x"}, '
      '{"id": "b"}, 3]}',
    )!;

    expect(decoded.contextUri, isNull);
    expect(decoded.items, hasLength(1));
    expect(decoded.items.single.duration, Duration.zero);
    expect(decoded.items.single.artists, '');
  });
}
