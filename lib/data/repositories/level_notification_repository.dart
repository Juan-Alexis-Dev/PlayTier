import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/like_level.dart';
import '../../domain/models/result.dart';
import '../../l10n/app_text.dart';
import '../services/notification/level_notification_service.dart';
import '../services/widget/level_widget_service.dart';
import 'levels_repository.dart';
import 'settings_repository.dart';

/// The Android notification with the current track and its level (FR-22).
///
/// It shows the same "current track + level" as the home screen widget
/// ([current], from `LevelWidgetRepository`), so both always agree. Its
/// buttons save the new level in the database: the levels stream then
/// updates the widget, the notification and the app (FR-22.3). It is not
/// a foreground service; if Android closes the app, Kotlin removes it.
class LevelNotificationRepository {
  LevelNotificationRepository({
    required this._service,
    required this._current,
    required this._levels,
    required this._settings,
  });

  final LevelNotificationService _service;
  final ValueListenable<LevelWidgetData?> _current;
  final LevelsRepository _levels;
  final SettingsRepository _settings;

  final _enabled = ValueNotifier(false);
  StreamSubscription<LevelChange>? _changesSub;
  bool _started = false;
  bool _visible = false;

  /// False on Linux and Windows: Settings hides the option.
  bool get isSupported => _service.isSupported;

  /// The Settings switch (FR-22.2). Off by default.
  ValueListenable<bool> get enabled => _enabled;

  /// Reads the setting and starts following the current track. Does
  /// nothing where there is no notification. Call once.
  Future<void> start() async {
    if (!_service.isSupported || _started) return;
    _started = true;
    _enabled.value = await _settings.isLevelNotificationEnabled();
    _current.addListener(_update);
    _changesSub = _service.changes.listen(_onChange);
    _update();
  }

  /// Turns the notification on or off. Turning it on asks for permission
  /// first; returns false (and stays off) if Android denied it.
  Future<bool> setEnabled(bool enabled) async {
    if (enabled && !await _service.requestPermission()) return false;
    _enabled.value = enabled;
    await _settings.setLevelNotificationEnabled(enabled);
    _update();
    return true;
  }

  void _update() {
    final data = _current.value;
    if (!_enabled.value || data == null || data.trackId == null) {
      if (_visible) {
        _visible = false;
        _run(_service.hide());
      }
      return;
    }
    _visible = true;
    final texts = AppText.current;
    final stars = data.stars;
    _run(
      _service.show((
        title: data.title,
        artists: data.artists,
        coverPath: data.coverPath,
        stars: stars,
        text: data.text,
        levelDescription: stars == null
            ? data.text
            : texts.likeLevelOfMax(stars, LikeLevel.max),
        color: data.starOn,
        channelName: texts.notificationChannelName,
        lowerLabel: texts.notificationLowerLevel,
        raiseLabel: texts.notificationRaiseLevel,
        openLabel: texts.notificationOpenApp,
      )),
    );
  }

  /// One level down or up, between 1 and 5, for the track on screen.
  Future<void> _onChange(LevelChange change) async {
    final data = _current.value;
    final trackId = data?.trackId;
    final stars = data?.stars;
    if (trackId == null || stars == null) return;
    final next = (stars + (change == LevelChange.raise ? 1 : -1)).clamp(
      LikeLevel.min,
      LikeLevel.max,
    );
    if (next == stars) return;
    final result = await _levels.setLevel(trackId, LikeLevel(next));
    if (result case Error(:final error)) {
      debugPrint('Level from the notification not saved: $error');
    }
  }

  void _run(Future<void> call) {
    unawaited(
      call.catchError((Object e) {
        debugPrint('Level notification not updated: $e');
      }),
    );
  }

  Future<void> dispose() async {
    _current.removeListener(_update);
    await _changesSub?.cancel();
    _enabled.dispose();
  }
}
