import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';

/// The PlayTier logo (`assets/icon/icon.png`), e.g. in onboarding and
/// Settings → About. Falls back to an icon if the image is missing.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  static const asset = 'assets/icon/icon.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      semanticLabel: context.l10n.playtierLogo,
      errorBuilder: (context, error, stackTrace) => Icon(
        Icons.queue_music,
        size: size,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }
}
