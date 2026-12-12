import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

/// Three equalizer bars for the track that is playing (FR-11.11).
///
/// The bars move while [playing]; they stay still while paused or when
/// the system asks to reduce motion.
class NowPlayingIndicator extends StatefulWidget {
  const NowPlayingIndicator({
    super.key,
    required this.playing,
    this.size = 20,
    this.color,
  });

  final bool playing;

  /// Height of the tallest bar; the indicator is square.
  final double size;

  /// Bar color; the theme's primary color by default.
  final Color? color;

  /// One full movement of the bars.
  static const period = Duration(milliseconds: 1100);

  /// Bar heights (fraction of [size]) when the bars do not move.
  static const stillHeights = [0.45, 0.9, 0.65];

  @override
  State<NowPlayingIndicator> createState() => _NowPlayingIndicatorState();
}

class _NowPlayingIndicatorState extends State<NowPlayingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: NowPlayingIndicator.period,
  );

  bool _moving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(NowPlayingIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  /// Starts or stops the bars after [NowPlayingIndicator.playing] or the
  /// reduce-motion setting changed.
  void _update() {
    _moving = widget.playing && !MediaQuery.disableAnimationsOf(context);
    if (_moving) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    final size = widget.size;
    final barWidth = size / 5;

    return Semantics(
      label: widget.playing ? context.l10n.nowPlaying : context.l10n.paused,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: size,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: barWidth,
                    height: size * _heightOf(i),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(barWidth / 2),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Height of bar [i] as a fraction of the size: each bar follows the
  /// same wave with its own offset, between 0.25 and 1.
  double _heightOf(int i) {
    if (!_moving) return NowPlayingIndicator.stillHeights[i];
    final phase = (_controller.value + i / 3) * 2 * math.pi;
    return 0.25 + 0.75 * math.sin(phase).abs();
  }
}
