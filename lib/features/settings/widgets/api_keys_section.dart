import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/router.dart';
import '../../../data/repositories/api_keys_repository.dart';
import '../../../domain/models/api_keys.dart';
import '../../../domain/models/api_kind.dart';
import '../../api_keys/api_key_info.dart';
import '../../../l10n/l10n.dart';

/// Settings → API keys: the Spotify Client ID (required) and the
/// ListenBrainz token (optional, Discover), each opens its edit screen.
class ApiKeysSection extends StatelessWidget {
  const ApiKeysSection({super.key});

  @override
  Widget build(BuildContext context) {
    final keys = context.read<ApiKeysRepository>().keys;
    return ValueListenableBuilder<ApiKeys>(
      valueListenable: keys,
      builder: (context, value, _) => Column(
        children: [
          for (final kind in ApiKind.values) _KeyTile(kind: kind, keys: value),
        ],
      ),
    );
  }
}

class _KeyTile extends StatelessWidget {
  const _KeyTile({required this.kind, required this.keys});

  final ApiKind kind;
  final ApiKeys keys;

  @override
  Widget build(BuildContext context) {
    final info = ApiKeyInfo.of(kind);
    final value = keys.valueOf(kind);
    final colors = Theme.of(context).colorScheme;
    final missing = value.isEmpty;
    final l10n = context.l10n;

    final status = missing
        ? (kind.isRequired
              ? l10n.apiKeyRequiredNotSet
              : l10n.apiKeyOptionalNotSet(info.service))
        : '${kind.isRequired ? l10n.apiKeyRequired : l10n.apiKeyOptional} '
              '· ${maskKey(value)}';

    return ListTile(
      leading: Icon(
        missing ? Icons.key_off : Icons.key,
        color: missing ? colors.error : null,
      ),
      title: Text(info.title),
      subtitle: Text(status),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(AppRoutes.apiKey(kind)),
    );
  }
}
