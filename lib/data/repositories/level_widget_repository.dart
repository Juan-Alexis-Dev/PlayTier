import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/models/like_level.dart';
import '../../domain/models/playback_state.dart';
import '../../l10n/app_text.dart';
import '../services/widget/level_widget_service.dart';
import 'levels_repository.dart';

/// Widget colors, from the app's theme (FR-21.1): the gradient of Home's
/// "Now playing" card and the colors on it.
typedef WidgetColors = ({
  int gradientStart,
  int gradientEnd,
  int starOn,
  int starOff,
  int text,
});

/// Gives the cover at [url] as a local file path (the disk cache the app's
/// covers already use), or null.
typedef CoverFile = Future<String?> Function(String url);

/// Keeps the Android home screen widget showing the current track and its
/// level (FR-21), like the "Now playing" card of Home. It listens to what
/// the app already receives (player state, levels in the database, covers
/// in the disk cache) and writes to the widget only when what it shows
/// changes: 0 API calls (FR-21.2). If Android closes the app, the
/// widget keeps the last state until the app runs again.
class LevelWidgetRepository {
  LevelWidgetRepository({
    required this._service,
    required this._states,
    required this._levels,
    this._loggedIn,
    this._coverFile,
  });

  final LevelWidgetService _service;
  final Stream<PlaybackState?> _states;
  final LevelsRepository _levels;
  final ValueListenable<bool>? _loggedIn;
  final CoverFile? _coverFile;

  StreamSubscription<PlaybackState?>? _stateSub;
  StreamSubscription<Map<String, int>>? _levelsSub;

  String? _trackId;
  String _title = '';
  String _artists = '';
  bool _playing = false;
  String? _coverUrl;
  String? _coverPath;
  Map<String, int> _levelsById = const {};
  WidgetColors _colors = const (
    gradientStart: 0xFF005230,
    gradientEnd: 0xFF0F4D59,
    starOn: 0xFF7DDBA4,
    starOff: 0x4D9AF7BE,
    text: 0xFF9AF7BE,
  );
  final _current = ValueNotifier<LevelWidgetData?>(null);

  /// What the widget shows now ("current track + level"). The level
  /// notification follows it too (FR-22.3). Null until the first change.
  ValueListenable<LevelWidgetData?> get current => _current;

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
    _playing = state?.isPlaying ?? false;
    final coverUrl = state?.coverUrl;
    if (coverUrl != _coverUrl) {
      // Placeholder until the new cover is on disk: never the old one.
      _coverUrl = coverUrl;
      _coverPath = null;
      unawaited(_loadCover(coverUrl));
    }
    _publish();
  }

  Future<void> _loadCover(String? url) async {
    final coverFile = _coverFile;
    if (url == null || coverFile == null) return;
    try {
      final path = await coverFile(url);
      if (url != _coverUrl) return; // the track changed meanwhile
      _coverPath = path;
      _publish();
    } on Object catch (e) {
      debugPrint('Widget cover not loaded: $e');
    }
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
      trackId: trackId,
      label: trackId == null
          ? ''
          : _playing
          ? texts.nowPlaying
          : texts.paused,
      title: trackId == null ? '' : _title,
      artists: trackId == null ? '' : _artists,
      coverPath: trackId == null ? null : _coverPath,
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
      gradientStart: _colors.gradientStart,
      gradientEnd: _colors.gradientEnd,
      starOn: _colors.starOn,
      starOff: _colors.starOff,
      textColor: _colors.text,
    );
    if (data == _current.value) return;
    _current.value = data;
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
    _current.dispose();
  }
}
