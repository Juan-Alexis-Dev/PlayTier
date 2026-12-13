import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/level_notification_repository.dart';
import '../../../l10n/l10n.dart';
import '../level_notification_view_model.dart';

/// Settings → Notification (Android only, FR-22.2): turns on the
/// notification with the current track and its level.
class LevelNotificationSection extends StatelessWidget {
  const LevelNotificationSection({super.key, required this.header});

  final Widget Function(String title) header;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<LevelNotificationRepository?>();
    if (repository == null || !repository.isSupported) {
      return const SizedBox.shrink();
    }
    return ChangeNotifierProvider(
      create: (_) => LevelNotificationViewModel(repository),
      child: Column(
        children: [
          const Divider(),
          header(context.l10n.settingsNotification),
          const _Switch(),
        ],
      ),
    );
  }
}

class _Switch extends StatelessWidget {
  const _Switch();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LevelNotificationViewModel>();
    final l10n = context.l10n;

    return SwitchListTile(
      secondary: const Icon(Icons.notifications_outlined),
      title: Text(l10n.settingsLevelNotification),
      subtitle: Text(l10n.settingsLevelNotificationSubtitle),
      value: vm.enabled,
      onChanged: vm.busy
          ? null
          : (enabled) async {
              final message = await vm.setEnabled(enabled);
              if (message == null || !context.mounted) return;
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text(message)));
            },
    );
  }
}
