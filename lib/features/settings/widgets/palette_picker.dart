import 'package:material_ui/material_ui.dart';

import '../../../domain/models/palette.dart';
import '../settings_view_model.dart';
import '../../../l10n/l10n.dart';

/// Palette section of Settings (FR-15): built-in and imported palettes
/// (tap to apply), export of any palette, delete of imported ones and
/// "Import palette".
class PalettePicker extends StatelessWidget {
  const PalettePicker({super.key, required this.vm});

  final SettingsViewModel vm;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final palette in vm.palettes)
          _PaletteTile(
            palette: palette,
            selected: palette.name == vm.palette.name,
            imported: vm.isImported(palette),
            vm: vm,
          ),
        ListTile(
          leading: const Icon(Icons.file_open_outlined),
          title: Text(context.l10n.paletteImport),
          subtitle: Text(context.l10n.paletteImportSubtitle),
          enabled: !vm.fileBusy,
          onTap: () async {
            final outcome = await vm.importPalette();
            if (!context.mounted) return;
            _show(context, outcome);
          },
        ),
      ],
    );
  }
}

class _PaletteTile extends StatelessWidget {
  const _PaletteTile({
    required this.palette,
    required this.selected,
    required this.imported,
    required this.vm,
  });

  final Palette palette;
  final bool selected;
  final bool imported;
  final SettingsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      leading: _Swatch(palette: palette),
      title: Text(palette.name),
      subtitle: Text(
        imported ? context.l10n.paletteImported : context.l10n.paletteBuiltIn,
      ),
      selected: selected,
      onTap: selected ? null : () => vm.selectPalette(palette),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (selected) Icon(Icons.check, color: colors.primary),
          PopupMenuButton<_Action>(
            tooltip: context.l10n.moreOptions,
            enabled: !vm.fileBusy,
            onSelected: (action) => _run(context, action),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _Action.export,
                child: Text(context.l10n.commonExport),
              ),
              if (imported)
                PopupMenuItem(
                  value: _Action.delete,
                  child: Text(context.l10n.commonDelete),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, _Action action) async {
    switch (action) {
      case _Action.export:
        final outcome = await vm.exportPalette(palette);
        if (!context.mounted) return;
        _show(context, outcome);
      case _Action.delete:
        final messenger = ScaffoldMessenger.of(context);
        final error = await vm.deletePalette(palette);
        if (error != null) {
          messenger.showSnackBar(SnackBar(content: Text(error)));
        }
    }
  }
}

enum _Action { export, delete }

/// Seed color with a ring of the background/surface overrides.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.palette});

  final Palette palette;

  @override
  Widget build(BuildContext context) {
    final ring = palette.surface ?? palette.background;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color(palette.seed),
        border: ring == null ? null : Border.all(color: Color(ring), width: 4),
      ),
    );
  }
}

/// Success → snack bar; failure → dialog with every error.
void _show(BuildContext context, PaletteFileOutcome? outcome) {
  if (outcome == null) return;
  if (!outcome.failed) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(outcome.message)));
    return;
  }
  showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(dialogContext.l10n.paletteFile),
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
