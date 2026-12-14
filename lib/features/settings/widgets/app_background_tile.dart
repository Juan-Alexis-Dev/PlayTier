import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../l10n/l10n.dart';
import '../app_background_view_model.dart';

/// Settings → Palette: an image from the device behind every screen.
class AppBackgroundTile extends StatelessWidget {
  const AppBackgroundTile({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AppBackgroundViewModel?>();
    if (vm == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final image = vm.image;

    Future<void> run(Future<String?> Function() action) async {
      final messenger = ScaffoldMessenger.of(context);
      final message = await action();
      if (message != null) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    }

    return ListTile(
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox.square(
          dimension: 48,
          child: image == null
              ? ColoredBox(
                  color: colors.surfaceContainerHighest,
                  child: Icon(Icons.wallpaper, color: colors.onSurfaceVariant),
                )
              : Image(image: image, fit: BoxFit.cover),
        ),
      ),
      title: Text(l10n.appBackground),
      subtitle: Text(l10n.appBackgroundSubtitle),
      onTap: vm.busy ? null : () => run(vm.pick),
      trailing: image == null
          ? null
          : IconButton(
              tooltip: l10n.appBackgroundRemove,
              onPressed: vm.busy ? null : () => run(vm.remove),
              icon: const Icon(Icons.delete_outline),
            ),
    );
  }
}
