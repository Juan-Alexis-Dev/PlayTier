import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import 'card_grid.dart';

/// Loading placeholder with the shape of the content that is coming
/// (NFR-13): grey blocks that pulse softly.
///
/// One [Skeleton] wraps a whole placeholder so its blocks pulse together.
/// Screen readers hear "Loading" once; with animations turned off in the
/// system the blocks do not pulse.
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, required this.child});

  final Widget child;

  /// One pulse, from dim to bright.
  static const pulse = Duration(milliseconds: 900);

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Skeleton.pulse,
    lowerBound: 0.45,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller
        ..stop()
        ..value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.loading,
      liveRegion: true,
      child: ExcludeSemantics(
        child: FadeTransition(opacity: _controller, child: widget.child),
      ),
    );
  }
}

/// A grey block: cover, text line or button placeholder.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 6,
  });

  /// Null fills the available width.
  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A text line that takes [widthFactor] of the available width.
class SkeletonLine extends StatelessWidget {
  const SkeletonLine({super.key, this.widthFactor = 1, this.height = 14});

  final double widthFactor;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: SkeletonBox(height: height),
    );
  }
}

/// Rows shaped like `TrackTile`: cover, title and artist.
class SkeletonTrackList extends StatelessWidget {
  const SkeletonTrackList({super.key, this.count = 8});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const SkeletonBox(width: 48, height: 48, radius: 4),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Different widths so it does not look like a grid.
                        SkeletonLine(widthFactor: 0.75 - (i % 3) * 0.12),
                        const SizedBox(height: 8),
                        SkeletonLine(
                          widthFactor: 0.45 - (i % 2) * 0.1,
                          height: 12,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Sliver grid of cards shaped like `PlaylistCard`, in the same
/// [CardGrid] layout as the real cards.
class SkeletonCardGrid extends StatelessWidget {
  const SkeletonCardGrid({super.key, this.count = 6});

  final int count;

  @override
  Widget build(BuildContext context) {
    return CardGrid(
      itemCount: count,
      itemBuilder: (context, index) => const Skeleton(child: SkeletonCard()),
    );
  }
}

/// One card shaped like `PlaylistCard`: square artwork, title and
/// subtitle. In a fixed-height grid cell the artwork shrinks first, like
/// the real card.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            const square = AspectRatio(
              aspectRatio: 1,
              child: SkeletonBox(radius: 8),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (constraints.hasBoundedHeight)
                  const Flexible(child: Center(child: square))
                else
                  square,
                const SizedBox(height: 10),
                const SkeletonLine(widthFactor: 0.8),
                const SizedBox(height: 6),
                const SkeletonLine(widthFactor: 0.5, height: 12),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Paragraph lines, e.g. lyrics or a description.
class SkeletonParagraph extends StatelessWidget {
  const SkeletonParagraph({
    super.key,
    this.lines = 6,
    this.lineHeight = 14,
    this.spacing = 10,
    this.center = false,
  });

  final int lines;
  final double lineHeight;
  final double spacing;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Skeleton(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: center
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < lines; i++) ...[
            if (i > 0) SizedBox(height: spacing),
            FractionallySizedBox(
              widthFactor: const [0.9, 0.7, 0.8, 0.6, 0.85][i % 5],
              child: SkeletonBox(height: lineHeight),
            ),
          ],
        ],
      ),
    );
  }
}
