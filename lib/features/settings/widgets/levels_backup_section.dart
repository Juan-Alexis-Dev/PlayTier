import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/levels_backup_repository.dart';
import '../levels_backup_view_model.dart';
import '../../../l10n/l10n.dart';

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
    final l10n = context.l10n;

    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.upload_file),
          title: Text(l10n.levelsExport),
          subtitle: Text(l10n.levelsExportSubtitle),
          enabled: !vm.busy,
          onTap: () => _export(context, vm),
        ),
        ListTile(
          leading: const Icon(Icons.download),
          title: Text(l10n.levelsImport),
          subtitle: Text(l10n.levelsImportSubtitle),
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
        title: Text(dialogContext.l10n.levelsImportTitle),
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
            child: Text(dialogContext.l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(dialogContext.l10n.levelsReplace),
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
        title: Text(dialogContext.l10n.levelsFile),
        content: Text(outcome.message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(dialogContext.l10n.commonOk),
          ),
        ],
      ),
    );
  }
}
