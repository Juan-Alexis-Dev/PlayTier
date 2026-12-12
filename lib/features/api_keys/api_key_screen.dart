import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'api_key_form.dart';
import 'api_key_info.dart';
import 'api_key_view_model.dart';
import '../../l10n/l10n.dart';

/// Edit one API key (Settings → API keys, or "Add token" in Discover).
/// Needs an [ApiKeyViewModel] above it.
class ApiKeyScreen extends StatelessWidget {
  const ApiKeyScreen({super.key});

  Future<void> _save(BuildContext context, String value) async {
    final vm = context.read<ApiKeyViewModel>();
    final info = ApiKeyInfo.of(vm.kind);
    final l10n = context.l10n;
    if (vm.changesSession(value)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.apiKeyChangeAppTitle),
          content: Text(l10n.apiKeyChangeAppBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.apiKeySaveAndLogOut),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final saved = await vm.save(value);
    if (!saved || !context.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.apiKeySaved(info.title))),
    );
    if (context.canPop()) context.pop(true);
  }

  Future<void> _remove(BuildContext context) async {
    final vm = context.read<ApiKeyViewModel>();
    final info = ApiKeyInfo.of(vm.kind);
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final removed = await vm.remove();
    if (!removed || !context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.apiKeyRemoved(info.title, info.service)),
      ),
    );
    if (context.canPop()) context.pop(false);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ApiKeyViewModel>();
    final info = ApiKeyInfo.of(vm.kind);

    return Scaffold(
      appBar: AppBar(title: Text(info.title)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: ApiKeyForm(
              kind: vm.kind,
              initialValue: vm.currentValue,
              busy: vm.busy,
              error: vm.error,
              onSave: (value) => _save(context, value),
              actions: [
                if (!vm.kind.isRequired && vm.hasValue)
                  TextButton(
                    onPressed: vm.busy ? null : () => _remove(context),
                    child: Text(context.l10n.commonRemove),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
