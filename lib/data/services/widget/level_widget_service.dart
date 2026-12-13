import 'dart:io';

import 'package:home_widget/home_widget.dart';

/// What the home screen widget shows (FR-21.1), laid out like the "Now
/// playing" card at the top of Home: cover, "Now playing"/"Paused",
/// title, artists, and the level as 1–5 stars (or a short text when there
/// are no stars to show), on the same gradient.
typedef LevelWidgetData = ({
  /// The track playing, or null when nothing is. Not drawn: the level
  /// notification (FR-22) uses it to change the level.
  String? trackId,

  /// "Now playing" or "Paused"; empty when nothing is playing.
  String label,

  /// Empty when nothing is playing.
  String title,
  String artists,

  /// The cover as a local file (the widget cannot download it), or null
  /// for the placeholder.
  String? coverPath,

  /// 1–5, or null to show [text] instead.
  int? stars,
  String text,
  String description,
  int gradientStart,
  int gradientEnd,
  int starOn,
  int starOff,
  int textColor,
});

/// The Android home screen widget (FR-21). Linux and Windows have none:
/// [LevelWidgetService.forPlatform] gives a service that does nothing.
abstract interface class LevelWidgetService {
  factory LevelWidgetService.forPlatform() => Platform.isAndroid
      ? AndroidLevelWidgetService()
      : const NoLevelWidgetService();

  bool get isSupported;

  Future<void> show(LevelWidgetData data);

  /// The widget was tapped while the app was running.
  Stream<void> get opened;

  /// The app was started by a tap on the widget.
  Future<bool> launchedFromWidget();
}

class AndroidLevelWidgetService implements LevelWidgetService {
  /// Kotlin class in `android/.../LevelWidgetProvider.kt`.
  static const providerName = 'LevelWidgetProvider';

  /// The URI the widget opens the app with (see the Kotlin provider).
  static final launchUri = Uri.parse('playtier://widget/now-playing');

  @override
  bool get isSupported => true;

  @override
  Future<void> show(LevelWidgetData data) async {
    await Future.wait([
      HomeWidget.saveWidgetData<String>('track_label', data.label),
      HomeWidget.saveWidgetData<String>('track_title', data.title),
      HomeWidget.saveWidgetData<String>('track_artists', data.artists),
      HomeWidget.saveWidgetData<String>('cover_path', data.coverPath ?? ''),
      HomeWidget.saveWidgetData<int>('level_stars', data.stars ?? 0),
      HomeWidget.saveWidgetData<String>('level_text', data.text),
      HomeWidget.saveWidgetData<String>('level_description', data.description),
      HomeWidget.saveWidgetData<int>(
        'color_gradient_start',
        data.gradientStart,
      ),
      HomeWidget.saveWidgetData<int>('color_gradient_end', data.gradientEnd),
      HomeWidget.saveWidgetData<int>('color_star_on', data.starOn),
      HomeWidget.saveWidgetData<int>('color_star_off', data.starOff),
      HomeWidget.saveWidgetData<int>('color_text', data.textColor),
    ]);
    await HomeWidget.updateWidget(androidName: providerName);
  }

  @override
  Stream<void> get opened => HomeWidget.widgetClicked
      .where((uri) => uri?.host == launchUri.host)
      .map((_) {});

  @override
  Future<bool> launchedFromWidget() async =>
      (await HomeWidget.initiallyLaunchedFromHomeWidget())?.host ==
      launchUri.host;
}

class NoLevelWidgetService implements LevelWidgetService {
  const NoLevelWidgetService();

  @override
  bool get isSupported => false;

  @override
  Future<void> show(LevelWidgetData data) async {}

  @override
  Stream<void> get opened => const Stream.empty();

  @override
  Future<bool> launchedFromWidget() async => false;
}
