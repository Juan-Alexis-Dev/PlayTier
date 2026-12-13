import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/level_widget_repository.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/services/widget/level_widget_service.dart';
import 'package:playtier/domain/models/playback_state.dart';

class MockLevels extends Mock implements LevelsRepository {}

/// Records what the widget was asked to show.
class FakeWidget implements LevelWidgetService {
  FakeWidget({this.isSupported = true});

  @override
  final bool isSupported;

  final shown = <LevelWidgetData>[];

  @override
  Future<void> show(LevelWidgetData data) async => shown.add(data);

  @override
  Stream<void> get opened => const Stream.empty();

  @override
  Future<bool> launchedFromWidget() async => false;
}

PlaybackState playing(String id, {bool isPlaying = true}) => PlaybackState(
  trackUri: 'spotify:track:$id',
  trackName: 'Song $id',
  artistNames: const ['Muse', 'Guest'],
  albumName: '',
  duration: const Duration(minutes: 3),
  position: Duration.zero,
  isPlaying: isPlaying,
  updatedAt: DateTime(2026),
  coverUrl: 'https://i.scdn.co/image/$id',
);

/// The Android widget shows the current track's level, on events only
/// (FR-21).
void main() {
  late MockLevels levels;
  late StreamController<PlaybackState?> player;
  late StreamController<Map<String, int>> levelChanges;
  late FakeWidget widget;
  late LevelWidgetRepository repo;
  late List<String> coversAsked;

  setUp(() {
    levels = MockLevels();
    player = StreamController.broadcast();
    levelChanges = StreamController.broadcast();
    when(levels.watchLevels).thenAnswer((_) => levelChanges.stream);
    widget = FakeWidget();
    coversAsked = [];
    repo = LevelWidgetRepository(
      service: widget,
      states: player.stream,
      levels: levels,
      coverFile: (url) async {
        coversAsked.add(url);
        return '/cache/${url.split('/').last}.jpg';
      },
    )..start();
  });
  tearDown(() async {
    await repo.dispose();
    await player.close();
    await levelChanges.close();
  });

  Future<void> settle() => pumpEventQueue();

  LevelWidgetData last() => widget.shown.last;

  test('nothing playing: a short text, no stars', () async {
    levelChanges.add({'t1': 4});
    await settle();

    expect(last().stars, isNull);
    expect(last().text, 'Nothing playing');
    expect(last().title, isEmpty);
    expect(last().label, isEmpty);
    expect(last().coverPath, isNull);
  });

  test('a track of the main playlist: its stars', () async {
    levelChanges.add({'t1': 4});
    player.add(playing('t1'));
    await settle();

    expect(last().title, 'Song t1');
    expect(last().artists, 'Muse, Guest');
    expect(last().stars, 4);
    expect(last().description, 'Song t1. Muse, Guest. Like level 4 of 5');
  });

  test('the current state is shared (level notification)', () async {
    levelChanges.add({'t1': 4});
    player.add(playing('t1'));
    await settle();

    expect(repo.current.value?.trackId, 't1');
    expect(repo.current.value, last());
  });

  test('like Home: "Now playing" or "Paused", and the cover', () async {
    levelChanges.add({'t1': 4});
    player.add(playing('t1'));
    await settle();
    expect(last().label, 'Now playing');
    expect(last().coverPath, '/cache/t1.jpg');

    player.add(playing('t1', isPlaying: false));
    await settle();
    expect(last().label, 'Paused');
    expect(coversAsked, ['https://i.scdn.co/image/t1'], reason: 'once');
  });

  test('a new track never shows the old cover', () async {
    levelChanges.add({'t1': 4});
    player.add(playing('t1'));
    await settle();

    player.add(playing('t2'));
    await settle();

    final t2 = widget.shown.where((d) => d.title == 'Song t2').toList();
    expect(t2.first.coverPath, isNull, reason: 'placeholder meanwhile');
    expect(t2.last.coverPath, '/cache/t2.jpg');
  });

  test('a level change from the app updates it; repeats are skipped', () async {
    levelChanges.add({'t1': 4});
    player.add(playing('t1'));
    await settle();
    final before = widget.shown.length;

    player.add(playing('t1')); // position updates: same track
    levelChanges.add({'t1': 4});
    await settle();
    expect(widget.shown.length, before);

    levelChanges.add({'t1': 5});
    await settle();
    expect(last().stars, 5);
    expect(widget.shown.length, before + 1);
  });

  test('a track outside the main playlist says so', () async {
    levelChanges.add({'t1': 4});
    player.add(playing('other'));
    await settle();

    expect(last().title, 'Song other', reason: 'the song is still shown');
    expect(last().stars, isNull);
    expect(last().text, 'Not in your main playlist');
  });

  test('it follows the theme colors', () async {
    levelChanges.add(const {});
    await settle();
    const colors = (
      gradientStart: 0xFF9AF7BE,
      gradientEnd: 0xFFB6EBFA,
      starOn: 0xFF006D3B,
      starOff: 0xFFC0C9C0,
      text: 0xFF171D19,
    );

    repo.setColors(colors);
    final count = widget.shown.length;
    repo.setColors(colors);

    expect(last().starOn, 0xFF006D3B);
    expect(last().gradientEnd, 0xFFB6EBFA);
    expect(widget.shown.length, count);
  });

  test('logged out: nothing playing, and no player listening', () async {
    final loggedIn = ValueNotifier(true);
    addTearDown(loggedIn.dispose);
    final other = FakeWidget();
    final withLogin = LevelWidgetRepository(
      service: other,
      states: player.stream,
      levels: levels,
      loggedIn: loggedIn,
    )..start();
    addTearDown(withLogin.dispose);
    levelChanges.add({'t1': 2});
    player.add(playing('t1'));
    await settle();
    expect(other.shown.last.stars, 2);

    loggedIn.value = false;
    await settle();

    expect(other.shown.last.stars, isNull);
    expect(player.hasListener, isTrue, reason: 'the first repository');
  });

  test('no widget on this platform: nothing is read', () {
    final none = LevelWidgetRepository(
      service: FakeWidget(isSupported: false),
      states: player.stream,
      levels: levels,
    )..start();
    addTearDown(none.dispose);

    verify(levels.watchLevels).called(1); // only the first repository
  });
}
