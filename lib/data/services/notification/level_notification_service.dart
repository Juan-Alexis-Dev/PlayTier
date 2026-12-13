import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

/// A button of the level notification (FR-22.1).
enum LevelChange { lower, raise }

/// What the level notification shows (FR-22.1), like the home screen
/// widget: title, artists, cover and the level as stars (or a short text).
typedef LevelNotificationData = ({
  String title,
  String artists,

  /// The cover as a local file, or null to show none.
  String? coverPath,

  /// 1–5, or null to show [text] instead (and no level buttons).
  int? stars,
  String text,

  /// Read by TalkBack instead of the stars: "Like level 4 of 5".
  String levelDescription,

  /// Accent color of the notification (the theme's primary).
  int color,

  // Labels in the app's language (it may differ from Android's).
  String channelName,
  String lowerLabel,
  String raiseLabel,
  String openLabel,
});

/// The Android notification with the current track and its level (FR-22).
/// Linux and Windows have none: [LevelNotificationService.forPlatform]
/// gives a service that does nothing.
abstract interface class LevelNotificationService {
  factory LevelNotificationService.forPlatform() => Platform.isAndroid
      ? AndroidLevelNotificationService()
      : const NoLevelNotificationService();

  bool get isSupported;

  Future<void> show(LevelNotificationData data);

  Future<void> hide();

  /// Asks Android for permission to post notifications (Android 13+).
  /// False if it was denied or notifications are off for the app.
  Future<bool> requestPermission();

  /// "Lower level" and "Raise level" taps.
  Stream<LevelChange> get changes;
}

/// Talks to `android/.../LevelNotification.kt` through a method channel.
class AndroidLevelNotificationService implements LevelNotificationService {
  AndroidLevelNotificationService() {
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'change') return;
      switch (call.arguments) {
        case 'lower':
          _changes.add(LevelChange.lower);
        case 'raise':
          _changes.add(LevelChange.raise);
      }
    });
  }

  /// Same name as `LevelNotification.CHANNEL` in Kotlin.
  static const _channel = MethodChannel('playtier/level_notification');

  final _changes = StreamController<LevelChange>.broadcast();

  @override
  bool get isSupported => true;

  @override
  Future<void> show(LevelNotificationData data) =>
      _channel.invokeMethod<void>('show', {
        'title': data.title,
        'artists': data.artists,
        'coverPath': data.coverPath ?? '',
        'stars': data.stars ?? 0,
        'text': data.text,
        'levelDescription': data.levelDescription,
        'color': data.color,
        'channelName': data.channelName,
        'lowerLabel': data.lowerLabel,
        'raiseLabel': data.raiseLabel,
        'openLabel': data.openLabel,
      });

  @override
  Future<void> hide() => _channel.invokeMethod<void>('hide');

  @override
  Future<bool> requestPermission() async =>
      await _channel.invokeMethod<bool>('requestPermission') ?? false;

  @override
  Stream<LevelChange> get changes => _changes.stream;
}

class NoLevelNotificationService implements LevelNotificationService {
  const NoLevelNotificationService();

  @override
  bool get isSupported => false;

  @override
  Future<void> show(LevelNotificationData data) async {}

  @override
  Future<void> hide() async {}

  @override
  Future<bool> requestPermission() async => false;

  @override
  Stream<LevelChange> get changes => const Stream.empty();
}
