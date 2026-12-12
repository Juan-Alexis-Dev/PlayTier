import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../data/repositories/smart_playlist_repository.dart';
import '../../l10n/l10n.dart';

/// Shows a short notice when a smart playlist gets new songs (FR-17.5):
/// "2 songs added to good kid". Wraps the tab shell; shows nothing when
/// there is no [SmartPlaylistRepository] above it (widget tests).
class SmartNotices extends StatefulWidget {
  const SmartNotices({super.key, required this.child});

  final Widget child;

  @override
  State<SmartNotices> createState() => _SmartNoticesState();
}

class _SmartNoticesState extends State<SmartNotices> {
  StreamSubscription<SmartAddition>? _subscription;

  @override
  void initState() {
    super.initState();
    final repository = context.read<SmartPlaylistRepository?>();
    _subscription = repository?.additions.listen(_show);
  }

  void _show(SmartAddition addition) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.smartAdded(addition.count, addition.name)),
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
