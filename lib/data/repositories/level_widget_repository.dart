import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/like_level.dart';
import '../../domain/models/playback_state.dart';
import '../../l10n/app_text.dart';
import '../services/widget/level_widget_service.dart';
import 'levels_repository.dart';

/// Widget colors, from the app's theme (FR-21.1).
typedef WidgetColors = ({int background, int starOn, int starOff, int text});

/// Keeps the Android home screen widget showing the current track's level
/// (FR-21). It listens to what the app already receives (player state,
/// levels in the database) and writes to the widget only when what it
/// shows changes: 0 API calls (FR-21.2). If Android closes the app, the
/// widget keeps the last state until the app runs again.
class LevelWidgetRepository {
  LevelWidgetRepository({
    required this._service,
    required this._states,
    required this._levels,
    this._loggedIn,
  });

  final LevelWidgetService _service;
  final Stream<PlaybackState?> _states;
  final LevelsRepository _levels;
  final ValueListenable<bool>? _loggedIn;

  StreamSubscription<PlaybackState?>? _stateSub;
  StreamSubscription<Map<String, int>>? _levelsSub;

  String? _trackId;
  String _title = '';
  String _artists = '';
  Map<String, int> _levelsById = const {};
  WidgetColors _colors = const (
    background: 0xFF1E2421,
    starOn: 0xFF7DDBA4,
    starOff: 0xFF404943,
    text: 0xFFDEE4DD,
  );
  LevelWidgetData? _shown;

  /// Starts following the player and the levels. Does nothing where there
  /// is no widget (Linux, Windows). Call once.
  void start() {
    if (!_service.isSupported || _levelsSub != null) return;
    _levelsSub = _levels.watchLevels().listen((levels) {
      _levelsById = levels;
      _publish();
    });
    final loggedIn = _loggedIn;
    if (loggedIn == null) {
      _stateSub = _states.listen(_onState);
    } else {
      loggedIn.addListener(_onLoginChanged);
      _onLoginChanged();
    }
  }

  void _onLoginChanged() {
    if (_loggedIn?.value ?? true) {
      _stateSub ??= _states.listen(_onState);
      return;
    }
    unawaited(_stateSub?.cancel());
    _stateSub = null;
    _onState(null);
  }

  void _onState(PlaybackState? state) {
    _trackId = state?.trackId;
    _title = state?.trackName ?? '';
    _artists = state?.artistNames.join(', ') ?? '';
    _publish();
  }

  /// The theme's colors; the widget follows palette and light/dark mode.
  void setColors(WidgetColors colors) {
    if (colors == _colors) return;
    _colors = colors;
    _publish();
  }

  void _publish() {
    if (!_service.isSupported) return;
    final texts = AppText.current;
    final trackId = _trackId;
    final level = trackId == null ? null : _levelsById[trackId];
    final levelText = level == null
        ? (trackId == null ? texts.widgetNothingPlaying : texts.widgetNotInMain)
        : texts.likeLevelOfMax(level, LikeLevel.max);
    final data = (
      title: trackId == null ? '' : _title,
      artists: trackId == null ? '' : _artists,
      stars: level,
      text: trackId == null
          ? texts.widgetNothingPlaying
          : level == null
          ? texts.widgetNotInMain
          : '',
      // Read by TalkBack: "Song, Artist. Like level 4 of 5".
      description: trackId == null
          ? levelText
          : [_title, _artists, levelText].where((t) => t.isNotEmpty).join('. '),
      background: _colors.background,
      starOn: _colors.starOn,
      starOff: _colors.starOff,
      textColor: _colors.text,
    );
    if (data == _shown) return;
    _shown = data;
    unawaited(
      _service.show(data).catchError((Object e) {
        debugPrint('Level widget not updated: $e');
      }),
    );
  }

  Future<void> dispose() async {
    _loggedIn?.removeListener(_onLoginChanged);
    await _stateSub?.cancel();
    await _levelsSub?.cancel();
  }
}
