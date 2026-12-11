import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/playback_cover_repository.dart';
import '../playback_cover_view_model.dart';

/// Settings → Playback cover: cover of the private playlist where
/// PlayTier writes what it plays ("PlayTier — Playback").
class PlaybackCoverSection extends StatelessWidget {
  const PlaybackCoverSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (context) =>
          PlaybackCoverViewModel(context.read<PlaybackCoverRepository>())
            ..load(),
      child: const _Tiles(),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlaybackCoverViewModel>();
    final colors = Theme.of(context).colorScheme;
    final preview = vm.preview;

    return Column(
      children: [
        ListTile(
          leading: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: SizedBox.square(
              dimension: 48,
              child: preview == null
                  ? ColoredBox(
                      color: colors.surfaceContainerHighest,
                      child: Icon(Icons.image, color: colors.onSurfaceVariant),
                    )
                  : Image.memory(preview, fit: BoxFit.cover),
            ),
          ),
          title: const Text('Import cover'),
          subtitle: Text(
            vm.isCustom
                ? 'Your image (JPEG or PNG)'
                : 'Default cover · JPEG or PNG, cropped to a square',
          ),
          enabled: !vm.busy,
          trailing: vm.busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: () => _run(context, vm.import),
        ),
        if (vm.isCustom)
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('Use default cover'),
            enabled: !vm.busy,
            onTap: () => _run(context, vm.useDefault),
          ),
      ],
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<String?> Function() action,
  ) async {
    final message = await action();
    if (!context.mounted || message == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
