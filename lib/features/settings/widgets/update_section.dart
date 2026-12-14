import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_info.dart';
import '../../../data/repositories/update_repository.dart';
import '../../../l10n/l10n.dart';
import '../update_view_model.dart';

/// Settings → About: "Version X is available" (a link to the GitHub
/// Release) and the switch of the daily check (FR-23).
class UpdateSection extends StatelessWidget {
  const UpdateSection({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.read<UpdateRepository?>();
    if (repository == null) return const SizedBox.shrink();
    return ChangeNotifierProvider(
      create: (_) => UpdateViewModel(repository),
      child: const _Tiles(),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<UpdateViewModel>();
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final update = vm.update;

    return Column(
      children: [
        if (update != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Card(
              margin: EdgeInsets.zero,
              color: colors.primaryContainer,
              child: ListTile(
                leading: Icon(
                  Icons.system_update,
                  color: colors.onPrimaryContainer,
                ),
                title: Text(
                  l10n.updateAvailable(update.version),
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
                subtitle: Text(
                  l10n.updateInstalled(AppInfo.version),
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
                trailing: Icon(
                  Icons.open_in_new,
                  size: 18,
                  color: colors.onPrimaryContainer,
                ),
                onTap: () => launchUrl(
                  Uri.parse(update.url),
                  mode: LaunchMode.externalApplication,
                ),
              ),
            ),
          ),
        SwitchListTile(
          secondary: const Icon(Icons.update),
          title: Text(l10n.updateCheck),
          subtitle: Text(l10n.updateCheckSubtitle),
          value: vm.enabled,
          onChanged: vm.setEnabled,
        ),
      ],
    );
  }
}
