import 'package:material_ui/material_ui.dart';

/// Square "cover" of Liked Songs (FR-16), which has no image: a heart on
/// the palette's container color. Same size as a `CoverImage`.
class LikedSongsCover extends StatelessWidget {
  const LikedSongsCover({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox.square(
        dimension: size,
        child: ColoredBox(
          color: colors.primaryContainer,
          child: Icon(
            Icons.favorite,
            size: size / 2,
            color: colors.onPrimaryContainer,
          ),
        ),
      ),
    );
  }
}
