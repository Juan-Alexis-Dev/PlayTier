import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../domain/models/api_kind.dart';
import 'api_key_info.dart';
import '../../l10n/l10n.dart';

/// Tells the user that [feature] needs a key they have not added, and
/// opens its screen if they want. True when the key was saved.
Future<bool> showMissingApiDialog(
  BuildContext context, {
  required ApiKind kind,
  required String feature,
}) async {
  final info = ApiKeyInfo.of(kind);
  final l10n = context.l10n;
  final add = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.key),
      title: Text(l10n.missingApiTitle(feature, info.title)),
      content: Text('${info.purpose}\n\n${info.effort}'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.notNow),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.missingApiAdd(info.service)),
        ),
      ],
    ),
  );
  if (add != true || !context.mounted) return false;
  return await context.push<bool>(AppRoutes.apiKey(kind)) ?? false;
}
