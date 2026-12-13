import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/level_notification_repository.dart';
import 'package:playtier/data/repositories/levels_repository.dart';
import 'package:playtier/data/repositories/settings_repository.dart';
import 'package:playtier/data/services/notification/level_notification_service.dart';
import 'package:playtier/data/services/widget/level_widget_service.dart';
import 'package:playtier/domain/models/like_level.dart';
import 'package:playtier/domain/models/result.dart';

class MockLevels extends Mock implements LevelsRepository {}

class MockSettings extends Mock implements SettingsRepository {}

/// Records what the notification was asked to do.
class FakeNotification implements LevelNotificationService {
  FakeNotification({this.isSupported = true});

  @override
  final bool isSupported;

  bool allowed = true;
  final shown = <LevelNotificationData>[];
  int hidden = 0;
  final changeTaps = StreamController<LevelChange>.broadcast();

  @override
  Future<void> show(LevelNotificationData data) async => shown.add(data);

  @override
  Future<void> hide() async => hidden++;

  @override
  Future<bool> requestPermission() async => allowed;

  @override
  Stream<LevelChange> get changes => changeTaps.stream;
}

LevelWidgetData state({String? trackId = 't1', int? stars = 3}) => (
  trackId: trackId,
  label: trackId == null ? '' : 'Now playing',
  title: trackId == null ? '' : 'Song',
  artists: trackId == null ? '' : 'Muse',
  coverPath: '/cache/t1.jpg',
  stars: stars,
  text: stars == null ? 'Not in your main playlist' : '',
  description: '',
  gradientStart: 0,
  gradientEnd: 0,
  starOn: 0xFF006D3B,
  starOff: 0,
  textColor: 0,
);

/// The Android notification shows the widget's "current track + level"
/// and changes the level from its buttons (FR-22).
void main() {
  setUpAll(() => registerFallbackValue(LikeLevel(1)));

  late MockLevels levels;
  late MockSettings settings;
  late ValueNotifier<LevelWidgetData?> current;
  late FakeNotification notification;
  late LevelNotificationRepository repo;

  Future<void> build({bool enabled = true}) async {
    when(settings.isLevelNotificationEnabled).thenAnswer((_) async => enabled);
    repo = LevelNotificationRepository(
      service: notification,
      current: current,
      levels: levels,
      settings: settings,
    );
    await repo.start();
  }

  setUp(() {
    levels = MockLevels();
    settings = MockSettings();
    current = ValueNotifier(state());
    notification = FakeNotification();
    when(() => levels.setLevel(any(), any()))
        .thenAnswer((_) async => const Result.ok(null));
    when(() => settings.setLevelNotificationEnabled(any()))
        .thenAnswer((_) async {});
  });
  tearDown(() async {
    await repo.dispose();
    await notification.changeTaps.close();
    current.dispose();
  });

  test('it shows what the widget shows', () async {
    await build();

    final shown = notification.shown.single;
    expect(shown.title, 'Song');
    expect(shown.artists, 'Muse');
    expect(shown.coverPath, '/cache/t1.jpg');
    expect(shown.stars, 3);
    expect(shown.levelDescription, 'Like level 3 of 5');
    expect(shown.raiseLabel, 'Raise level');
  });

  test('off by default: nothing is shown', () async {
    await build(enabled: false);

    expect(notification.shown, isEmpty);
    expect(repo.enabled.value, isFalse);
  });

  test('it follows the widget, and hides with nothing playing', () async {
    await build();

    current.value = state(stars: 5);
    expect(notification.shown.last.stars, 5);

    current.value = state(trackId: null, stars: null);
    expect(notification.hidden, 1);
  });

  test('Raise and Lower save the level, between 1 and 5', () async {
    await build();

    notification.changeTaps.add(LevelChange.raise);
    await pumpEventQueue();
    verify(() => levels.setLevel('t1', LikeLevel(4))).called(1);

    notification.changeTaps.add(LevelChange.lower);
    await pumpEventQueue();
    verify(() => levels.setLevel('t1', LikeLevel(2))).called(1);

    clearInteractions(levels);
    current.value = state(stars: 5);
    notification.changeTaps.add(LevelChange.raise);
    await pumpEventQueue();
    verifyNever(() => levels.setLevel(any(), any()));
  });

  test('no level buttons for a track outside the main playlist', () async {
    current.value = state(stars: null);
    await build();

    notification.changeTaps.add(LevelChange.raise);
    await pumpEventQueue();
    verifyNever(() => levels.setLevel(any(), any()));
    expect(
      notification.shown.last.levelDescription,
      'Not in your main playlist',
    );
  });

  test('turning it on asks for permission; denied stays off', () async {
    await build(enabled: false);
    notification.allowed = false;

    expect(await repo.setEnabled(true), isFalse);
    expect(repo.enabled.value, isFalse);
    verifyNever(() => settings.setLevelNotificationEnabled(any()));

    notification.allowed = true;
    expect(await repo.setEnabled(true), isTrue);
    expect(repo.enabled.value, isTrue);
    expect(notification.shown, isNotEmpty);
    verify(() => settings.setLevelNotificationEnabled(true)).called(1);

    await repo.setEnabled(false);
    expect(notification.hidden, 1);
  });

  test('no notification on this platform: the setting is not read', () async {
    notification = FakeNotification(isSupported: false);
    await build();

    expect(repo.isSupported, isFalse);
    verifyNever(settings.isLevelNotificationEnabled);
  });
}
