import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'api_key_form.dart';
import 'api_key_info.dart';
import 'api_key_view_model.dart';

/// Edit one API key (Settings → API keys, or "Add token" in Discover).
/// Needs an [ApiKeyViewModel] above it.
class ApiKeyScreen extends StatelessWidget {
  const ApiKeyScreen({super.key});

  Future<void> _save(BuildContext context, String value) async {
    final vm = context.read<ApiKeyViewModel>();
    final info = ApiKeyInfo.of(vm.kind);
    if (vm.changesSession(value)) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Use another Spotify app?'),
          content: const Text(
            'Your session belongs to the current Client ID, so you will be '
            'logged out and need to log in again. Your levels and '
            'playlists stay on this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Save and log out'),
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
    messenger.showSnackBar(SnackBar(content: Text('${info.title} saved')));
    if (context.canPop()) context.pop(true);
  }

  Future<void> _remove(BuildContext context) async {
    final vm = context.read<ApiKeyViewModel>();
    final info = ApiKeyInfo.of(vm.kind);
    final messenger = ScaffoldMessenger.of(context);
    final removed = await vm.remove();
    if (!removed || !context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          '${info.title} removed. ${info.service} '
          'features are off.',
        ),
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
                    child: const Text('Remove'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
