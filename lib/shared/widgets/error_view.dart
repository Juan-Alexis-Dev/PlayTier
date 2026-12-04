import 'package:material_ui/material_ui.dart';

/// Centered error: icon, message, an optional Retry button and an
/// optional second action (e.g. "Open Spotify").
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.message,
    this.icon = Icons.error_outline,
    this.onRetry,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final IconData icon;

  /// Shows a "Retry" button when not null.
  final VoidCallback? onRetry;

  /// Second button, shown when both [actionLabel] and [onAction] are set.
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actionLabel = this.actionLabel;
    final onAction = this.onAction;
    final onRetry = this.onRetry;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge,
          ),
          if (onRetry != null || (actionLabel != null && onAction != null)) ...[
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (onRetry != null)
                  FilledButton.tonalIcon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                if (actionLabel != null && onAction != null)
                  OutlinedButton(
                    onPressed: onAction,
                    child: Text(actionLabel),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
