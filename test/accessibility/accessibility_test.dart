import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/app/theme/app_theme.dart';
import 'package:playtier/app/theme/preset_palettes.dart';
import 'package:playtier/domain/models/discover_mode.dart';
import 'package:playtier/domain/models/palette.dart';
import 'package:playtier/domain/models/track.dart';
import 'package:playtier/features/playlist/widgets/action_row.dart';
import 'package:playtier/features/playlist/widgets/playlist_header.dart';
import 'package:playtier/features/playlist/widgets/track_tile.dart';
import 'package:playtier/features/search_discover/widgets/discover_card.dart';
import 'package:playtier/shared/widgets/card_grid.dart';
import 'package:playtier/shared/widgets/cover_image.dart';
import 'package:playtier/shared/widgets/empty_state.dart';
import 'package:playtier/shared/widgets/error_view.dart';
import 'package:playtier/shared/widgets/level_stars.dart';
import 'package:playtier/shared/widgets/playlist_card.dart';

/// Accessibility checks (v1.0): large system font sizes, Android tap
/// targets, labels on every tappable element and text contrast, on the
/// widgets every screen is built from.

const _song = Track(
  id: 't1',
  uri: 'spotify:track:t1',
  name: 'A rather long track name that needs more than one line',
  artistIds: ['a1'],
  albumId: 'al1',
  albumName: 'Album',
  duration: Duration(minutes: 4, seconds: 13),
);

/// A phone-sized page with the main building blocks of the app.
Widget _page() {
  void noop() {}
  return CustomScrollView(
    slivers: [
      const SliverToBoxAdapter(
        child: PlaylistHeader(
          name: 'My main playlist with a long name',
          trackCount: 2000,
          totalDuration: Duration(hours: 120, minutes: 5),
        ),
      ),
      SliverToBoxAdapter(
        child: ActionRow(
          onPlay: noop,
          onShuffle: noop,
          onSort: noop,
          onNewSubplaylist: noop,
          onAddMusic: noop,
          onMore: noop,
        ),
      ),
      SliverToBoxAdapter(
        child: TrackTile(
          track: _song,
          artists: 'First Artist, Second Artist',
          level: 3,
          onTap: noop,
          onMore: noop,
        ),
      ),
      SliverToBoxAdapter(
        child: Center(child: LevelStars(level: 3, onChanged: (_) {})),
      ),
      SliverToBoxAdapter(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: DiscoverCard(
                  mode: DiscoverMode.fromArtists,
                  onTap: noop,
                ),
              ),
              Expanded(
                child: DiscoverCard(mode: DiscoverMode.toTry, onTap: noop),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.all(16),
        sliver: CardGrid(
          itemCount: 4,
          itemBuilder: (context, index) => PlaylistCard(
            artwork: const CoverImage(null, size: double.infinity),
            title: 'Playlist number $index with a long name',
            subtitle: 'PlayTier · 120 tracks',
            onTap: noop,
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: ErrorView(
          message:
              'Could not reach the server. Check your internet '
              'connection and try again.',
          onRetry: noop,
          actionLabel: 'Open Spotify',
          onAction: noop,
        ),
      ),
      SliverToBoxAdapter(
        child: EmptyState(
          icon: Icons.filter_alt_off,
          message: 'No tracks match these filters.',
          actionLabel: 'Clear filters',
          onAction: noop,
        ),
      ),
    ],
  );
}

Future<void> _pump(
  WidgetTester tester, {
  double textScale = 1,
  Palette palette = PresetPalettes.defaultPalette,
}) async {
  // A small phone: 360 × 740 logical pixels.
  tester.view.physicalSize = const Size(1080, 2220);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.fromPalette(palette),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(body: _page()),
    ),
  );
  await tester.pumpAndSettle();
}

/// Scrolls through the whole page; an overflow anywhere fails the test.
Future<void> _scrollToEnd(WidgetTester tester) async {
  final scrollable = find.byType(Scrollable).first;
  for (var i = 0; i < 20; i++) {
    await tester.drag(scrollable, const Offset(0, -400));
    await tester.pumpAndSettle();
  }
}

void main() {
  group('large text (Android maximum font size ≈ 2×)', () {
    for (final scale in [1.3, 2.0]) {
      testWidgets('nothing overflows at ${scale}x', (tester) async {
        await _pump(tester, textScale: scale);
        await _scrollToEnd(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('tap targets are at least 48 × 48 and labeled', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('the level stars say the current level', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);

    expect(find.bySemanticsLabel('Like level 3 of 5'), findsOneWidget);
    semantics.dispose();
  });

  group('text contrast', () {
    for (final palette in PresetPalettes.all) {
      testWidgets(palette.name, (tester) async {
        final semantics = tester.ensureSemantics();
        await _pump(tester, palette: palette);

        await expectLater(tester, meetsGuideline(textContrastGuideline));
        semantics.dispose();
      });
    }
  });
}
