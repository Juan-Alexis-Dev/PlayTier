import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/router.dart';
import '../../app/theme/app_colors.dart';
import '../../domain/models/lyrics.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_view.dart';
import 'lyrics_view_model.dart';
import '../../l10n/l10n.dart';
import '../../shared/widgets/skeleton.dart';

/// Lyrics of the current track (FR-13). Replaces the song view: the top
/// shows the playlist, track and artist with a back button (FR-13.1); the
/// rest is only lyrics (FR-13.2). Synced lyrics highlight and scroll to
/// the current line (FR-13.3); plain lyrics are shown as text (FR-13.4).
class LyricsScreen extends StatelessWidget {
  const LyricsScreen({super.key});

  static const maxWidth = 640.0;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<LyricsViewModel>();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: context.l10n.lyricsBack,
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go(AppRoutes.nowPlaying),
        ),
        centerTitle: true,
        title: _Title(vm: vm),
      ),
      body: SafeArea(child: _Body(vm: vm)),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.vm});

  final LyricsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final track = vm.track;
    final contextName = vm.contextName;
    if (track == null) return Text(context.l10n.lyrics);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (contextName != null)
          Text(
            contextName,
            style: text.labelSmall?.copyWith(color: colors.onSurfaceVariant),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        Text(
          track.trackName,
          style: text.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          track.artistNames.join(', '),
          style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.vm});

  final LyricsViewModel vm;

  @override
  Widget build(BuildContext context) {
    if (vm.track == null) {
      return Center(
        child: EmptyState(
          icon: Icons.music_off,
          message: context.l10n.lyricsNothingPlaying,
        ),
      );
    }
    if (vm.loading) {
      // Shaped like the lyrics: wide lines in the same column.
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: LyricsScreen.maxWidth),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 56),
            child: SkeletonParagraph(lines: 9, lineHeight: 22, spacing: 22),
          ),
        ),
      );
    }
    if (vm.error case final error?) {
      return Center(
        child: ErrorView(message: error, onRetry: vm.retry),
      );
    }

    final lyrics = vm.lyrics;
    if (lyrics == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [Text(context.l10n.lyricsNone), const _LrcLibCredit()],
        ),
      );
    }
    if (!lyrics.isSynced) return _PlainLyrics(text: lyrics.plainText ?? '');
    return _SyncedLyrics(lines: lyrics.lines, current: vm.currentLine);
  }
}

class _PlainLyrics extends StatelessWidget {
  const _PlainLyrics({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: LyricsScreen.maxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SelectableText(
                text,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 24),
              const _LrcLibCredit(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Timed lines with the [current] one highlighted and kept in view.
///
/// After the user scrolls, auto-scroll waits [_userPause] so it does not
/// pull the list back while they read.
class _SyncedLyrics extends StatefulWidget {
  const _SyncedLyrics({required this.lines, required this.current});

  final List<LyricLine> lines;
  final int? current;

  @override
  State<_SyncedLyrics> createState() => _SyncedLyricsState();
}

class _SyncedLyricsState extends State<_SyncedLyrics> {
  static const _userPause = Duration(seconds: 4);

  late List<GlobalKey> _keys = _newKeys();
  DateTime? _userScrolledAt;

  List<GlobalKey> _newKeys() => [for (final _ in widget.lines) GlobalKey()];

  @override
  void initState() {
    super.initState();
    _scrollAfterFrame(animate: false);
  }

  @override
  void didUpdateWidget(_SyncedLyrics old) {
    super.didUpdateWidget(old);
    if (!identical(old.lines, widget.lines)) {
      _keys = _newKeys();
      _userScrolledAt = null;
      _scrollAfterFrame(animate: false);
    } else if (old.current != widget.current) {
      _scrollAfterFrame(animate: true);
    }
  }

  void _scrollAfterFrame({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final index = widget.current;
      if (index == null || index >= _keys.length) return;
      final scrolledAt = _userScrolledAt;
      if (scrolledAt != null &&
          DateTime.now().difference(scrolledAt) < _userPause) {
        return;
      }
      final lineContext = _keys[index].currentContext;
      if (lineContext == null) return;
      Scrollable.ensureVisible(
        lineContext,
        alignment: 0.4,
        duration: animate ? const Duration(milliseconds: 300) : Duration.zero,
        curve: Curves.easeOut,
      );
    });
  }

  bool _onScroll(ScrollNotification notification) {
    // Only finger/mouse drags; ensureVisible has no drag details.
    if (notification is ScrollUpdateNotification &&
        notification.dragDetails != null) {
      _userScrolledAt = DateTime.now();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlight =
        theme.extension<AppColors>()?.lyricsHighlight ??
        theme.colorScheme.primary;
    final base = theme.textTheme.headlineSmall ?? const TextStyle();
    final current = widget.current;

    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: LyricsScreen.maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, line) in widget.lines.indexed)
                  Padding(
                    key: _keys[i],
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 200),
                      style: base.copyWith(
                        fontWeight: FontWeight.w600,
                        color: i == current
                            ? highlight
                            : theme.colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.6,
                              ),
                      ),
                      child: Text(line.text.isEmpty ? '♪' : line.text),
                    ),
                  ),
                const SizedBox(height: 24),
                const _LrcLibCredit(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// LRCLIB attribution (FR-13.5).
class _LrcLibCredit extends StatelessWidget {
  const _LrcLibCredit();

  static final _url = Uri.https('lrclib.net');

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: () => launchUrl(_url, mode: LaunchMode.externalApplication),
        icon: const Icon(Icons.open_in_new, size: 18),
        label: Text(context.l10n.lyricsFromLrcLib),
      ),
    );
  }
}
