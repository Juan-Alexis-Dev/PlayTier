import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/levels_backup_repository.dart';
import '../levels_backup_view_model.dart';

/// Settings → Like levels (FR-3.5): export and import the levels file.
/// Import shows a summary and only replaces the levels after "Replace".
class LevelsBackupSection extends StatelessWidget {
  const LevelsBackupSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          LevelsBackupViewModel(context.read<LevelsBackupRepository>()),
      child: const _Tiles(),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LevelsBackupViewModel>();

    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.upload_file),
          title: const Text('Export like levels'),
          subtitle: const Text(
            'Levels 2–5 and permanent playlists, to copy to another device',
          ),
          enabled: !vm.busy,
          onTap: () => _export(context, vm),
        ),
        ListTile(
          leading: const Icon(Icons.download),
          title: const Text('Import like levels'),
          subtitle: const Text('Replaces the levels on this device'),
          enabled: !vm.busy,
          trailing: vm.busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: () => _import(context, vm),
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, LevelsBackupViewModel vm) async {
    final outcome = await vm.export();
    if (!context.mounted) return;
    if (outcome != null) _show(context, outcome);
  }

  Future<void> _import(BuildContext context, LevelsBackupViewModel vm) async {
    final picked = await vm.pickImport();
    if (!context.mounted || picked == null) return;
    final preview = picked.preview;
    if (preview == null) {
      final outcome = picked.outcome;
      if (outcome != null) _show(context, outcome);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import like levels?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in LevelsBackupViewModel.summaryLines(preview))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(line),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Replace levels'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;

    final outcome = await vm.apply(preview);
    if (!context.mounted) return;
    _show(context, outcome);
  }

  /// Success → snack bar; failure → dialog with every error.
  void _show(BuildContext context, LevelsFileOutcome outcome) {
    if (!outcome.failed) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(outcome.message)));
      return;
    }
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Levels file'),
        content: Text(outcome.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
