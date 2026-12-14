import 'package:material_ui/material_ui.dart';

/// Draws [image] behind [child], under a layer of the theme's surface
/// color so text stays readable in light and dark mode. Scaffolds are
/// made transparent so the image shows through them; app bars, cards and
/// the navigation bar keep their own colors.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.image, required this.child});

  /// How much of the surface color covers the image (0–1).
  static const veil = 0.82;

  final ImageProvider image;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final surface = theme.colorScheme.surface;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        image: DecorationImage(
          image: image,
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(
            surface.withValues(alpha: veil),
            BlendMode.srcOver,
          ),
        ),
      ),
      child: Theme(
        data: theme.copyWith(scaffoldBackgroundColor: Colors.transparent),
        child: child,
      ),
    );
  }
}
