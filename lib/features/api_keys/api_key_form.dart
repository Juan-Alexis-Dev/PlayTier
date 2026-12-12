import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/models/api_kind.dart';
import 'api_key_info.dart';
import '../../l10n/l10n.dart';

/// One API key: why PlayTier needs it, where to get it, the setup steps
/// (with values to copy) and the field to paste it.
///
/// Used by the first-launch screens (onboarding) and Settings → API keys;
/// the parent gives the buttons next to Save ([actions]).
class ApiKeyForm extends StatefulWidget {
  const ApiKeyForm({
    super.key,
    required this.kind,
    required this.initialValue,
    required this.onSave,
    this.saveLabel,
    this.busy = false,
    this.error,
    this.actions = const [],
  });

  final ApiKind kind;

  /// Current key (or the compiled default), to edit or confirm.
  final String initialValue;
  final ValueChanged<String> onSave;

  /// Text of the save button; "Save" when null.
  final String? saveLabel;
  final bool busy;

  /// Why the last save failed.
  final String? error;

  /// Extra buttons (Skip, Back, Remove), shown before Save.
  final List<Widget> actions;

  @override
  State<ApiKeyForm> createState() => _ApiKeyFormState();
}

class _ApiKeyFormState extends State<ApiKeyForm> {
  late final _controller = TextEditingController(text: widget.initialValue);

  /// Tokens are hidden until the user asks to see them.
  late bool _hidden = widget.kind == ApiKind.listenBrainz;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (widget.busy) return;
    widget.onSave(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    final info = ApiKeyInfo.of(widget.kind);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final warning = info.missingWarning;
    final error = widget.error;

    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(info.title, style: theme.textTheme.headlineSmall),
            ),
            Chip(
              label: Text(
                widget.kind.isRequired
                    ? context.l10n.apiKeyRequired
                    : context.l10n.apiKeyOptional,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(info.purpose, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 12),
        _Note(
          icon: widget.kind.isRequired ? Icons.build_outlined : Icons.login,
          text: info.effort,
        ),
        if (warning != null) ...[
          const SizedBox(height: 8),
          _Note(
            icon: Icons.info_outline,
            text: warning,
            color: colors.tertiary,
          ),
        ],
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.tonalIcon(
            onPressed: () => launchUrl(
              Uri.parse(info.url),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new),
            label: Text(info.urlLabel),
          ),
        ),
        const SizedBox(height: 16),
        for (final (index, step) in info.steps.indexed)
          _StepTile(number: index + 1, step: step),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          enabled: !widget.busy,
          obscureText: _hidden,
          autocorrect: false,
          enableSuggestions: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
          decoration: InputDecoration(
            labelText: info.fieldLabel,
            hintText: info.fieldHint,
            border: const OutlineInputBorder(),
            errorText: error,
            errorMaxLines: 4,
            suffixIcon: widget.kind == ApiKind.listenBrainz
                ? IconButton(
                    tooltip: _hidden
                        ? context.l10n.showToken
                        : context.l10n.hideToken,
                    icon: Icon(
                      _hidden ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () => setState(() {
                      _hidden = !_hidden;
                    }),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          runSpacing: 8,
          children: [
            ...widget.actions,
            FilledButton(
              onPressed: widget.busy ? null : _save,
              child: widget.busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(widget.saveLabel ?? context.l10n.commonSave),
            ),
          ],
        ),
      ],
    );
  }
}

/// Icon and short text (effort, missing features).
class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.text, this.color});

  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: color ?? theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );
  }
}

/// A numbered setup step with its values to copy.
class _StepTile extends StatelessWidget {
  const _StepTile({required this.number, required this.step});

  final int number;
  final SetupStep step;

  Future<void> _copy(BuildContext context, CopyValue value) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = context.l10n.copiedValue(value.label);
    await Clipboard.setData(ClipboardData(text: value.value));
    messenger.showSnackBar(SnackBar(content: Text(copied)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 12,
            child: Text('$number', style: theme.textTheme.labelMedium),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(step.text, style: theme.textTheme.bodyMedium),
                for (final value in step.copy)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(value.label),
                    subtitle: SelectableText(
                      value.value,
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                    trailing: IconButton(
                      tooltip: context.l10n.copyValue(value.label),
                      icon: const Icon(Icons.copy),
                      onPressed: () => _copy(context, value),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
