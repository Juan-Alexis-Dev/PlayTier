import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/queue_locator.dart';

void main() {
  // A weighted round: F has 3 copies, E 2.
  const round = ['F', 'B', 'E', 'D', 'F', 'A', 'C', 'E', 'F'];

  test('same track: stays where it is', () {
    expect(QueueLocator.locate(round, 'F', from: 4), 4);
  });

  test('next: the following copy, not an earlier one', () {
    expect(QueueLocator.locate(round, 'A', from: 4), 5);
    expect(QueueLocator.locate(round, 'F', from: 7), 8);
  });

  test('previous: one back, even when a copy comes later', () {
    // From 5 (A) back to 4 (F); F also appears at 8.
    expect(QueueLocator.locate(round, 'F', from: 5), 4);
  });

  test('skips forward: the nearest copy ahead', () {
    // From 4 (F): 5 is A, 3 is D, so E is found ahead at 7, not at 2.
    expect(QueueLocator.locate(round, 'E', from: 4), 7);
    expect(QueueLocator.locate(round, 'C', from: 0), 6);
  });

  test('after the end: from the start (Spotify repeated the playlist)', () {
    expect(QueueLocator.locate(round, 'B', from: 8), 1);
    expect(QueueLocator.locate(round, 'F', from: 8), 8);
  });

  test('not in the queue: null', () {
    expect(QueueLocator.locate(round, 'Z', from: 2), isNull);
    expect(QueueLocator.locate(const [], 'A'), isNull);
  });

  test('a position out of range is clamped', () {
    expect(QueueLocator.locate(round, 'F', from: 99), 8);
    expect(QueueLocator.locate(round, 'F', from: -3), 0);
  });
}
