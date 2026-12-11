import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/domain/models/track.dart';
import 'package:playtier/features/playlist/widgets/track_tile.dart';
import 'package:playtier/shared/widgets/now_playing_indicator.dart';

const song = Track(
  id: 't1',
  uri: 'spotify:track:t1',
  name: 'Heavy',
  artistIds: ['a1'],
  albumId: 'al1',
  albumName: 'Album',
  duration: Duration(minutes: 4, seconds: 13),
);

void main() {
  Future<void> pumpTile(
    WidgetTester tester, {
    int? level,
    VoidCallback? onMore,
    VoidCallback? onLongPress,
    bool isCurrent = false,
    bool isPlaying = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TrackTile(
            track: song,
            artists: 'The Marías',
            level: level,
            onMore: onMore,
            onLongPress: onLongPress,
            isCurrent: isCurrent,
            isPlaying: isPlaying,
          ),
        ),
      ),
    );
  }

  testWidgets('shows the level badge for levels 2–5', (tester) async {
    await pumpTile(tester, level: 3);

    expect(find.text('3'), findsOneWidget);
    expect(find.byIcon(Icons.star), findsOneWidget);
    expect(find.text('4:13'), findsOneWidget);
  });

  testWidgets('no badge for level 1 or no level', (tester) async {
    await pumpTile(tester, level: 1);
    expect(find.byIcon(Icons.star), findsNothing);

    await pumpTile(tester);
    expect(find.byIcon(Icons.star), findsNothing);
  });

  testWidgets('the More options button appears only with onMore', (
    tester,
  ) async {
    await pumpTile(tester);
    expect(find.byTooltip('More options'), findsNothing);

    var opened = false;
    await pumpTile(tester, onMore: () => opened = true);
    await tester.tap(find.byTooltip('More options'));

    expect(opened, isTrue);
  });

  testWidgets('a long press calls onLongPress', (tester) async {
    var pressed = false;
    await pumpTile(tester, onLongPress: () => pressed = true);

    await tester.longPress(find.text('Heavy'));

    expect(pressed, isTrue);
  });

  // The bars of a playing track repeat forever: pump(), not
  // pumpAndSettle().
  testWidgets('the playing track is highlighted with the bars (FR-11.11)', (
    tester,
  ) async {
    await pumpTile(tester, isCurrent: true, isPlaying: true);

    expect(tester.widget<ListTile>(find.byType(ListTile)).selected, isTrue);
    expect(find.byType(NowPlayingIndicator), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Now playing')), findsWidgets);
  });

  testWidgets('a paused current track keeps the highlight', (tester) async {
    await pumpTile(tester, isCurrent: true);

    expect(tester.widget<ListTile>(find.byType(ListTile)).selected, isTrue);
    expect(find.bySemanticsLabel(RegExp('Paused')), findsWidgets);
  });

  testWidgets('other tracks are not highlighted', (tester) async {
    await pumpTile(tester, isPlaying: true);

    expect(tester.widget<ListTile>(find.byType(ListTile)).selected, isFalse);
    expect(find.byType(NowPlayingIndicator), findsNothing);
  });

  testWidgets('the highlight does not change the row height', (tester) async {
    await pumpTile(tester);
    final normal = tester.getSize(find.byType(ListTile)).height;

    await pumpTile(tester, isCurrent: true, isPlaying: true);
    final current = tester.getSize(find.byType(ListTile)).height;

    expect(current, normal);
  });
}
