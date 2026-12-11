import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/domain/models/track.dart';
import 'package:playtier/features/playlist/widgets/track_options_sheet.dart';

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
  TrackOption? chosen;

  /// Shows a button that opens the sheet; [chosen] gets what it returns.
  Future<void> openSheet(
    WidgetTester tester, {
    int? level = 2,
    bool canRemove = false,
  }) async {
    chosen = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                chosen = await TrackOptionsSheet.show(
                  context,
                  track: song,
                  artists: 'The Marías',
                  level: level,
                  canRemove: canRemove,
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('"Add to queue" closes with AddToQueueOption', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text('Add to queue'));
    await tester.pumpAndSettle();

    expect(chosen, isA<AddToQueueOption>());
  });

  testWidgets('a star closes with SetLevelOption', (tester) async {
    await openSheet(tester);

    await tester.tap(find.byTooltip('Level 4'));
    await tester.pumpAndSettle();

    expect(chosen, isA<SetLevelOption>());
    expect((chosen! as SetLevelOption).level, 4);
  });

  testWidgets('outside the main playlist: no level, queue still works', (
    tester,
  ) async {
    await openSheet(tester, level: null);

    expect(find.textContaining('Not in your main playlist'), findsOneWidget);
    await tester.tap(find.text('Add to queue'));
    await tester.pumpAndSettle();

    expect(chosen, isA<AddToQueueOption>());
  });

  testWidgets('no "Remove from playlist" by default', (tester) async {
    await openSheet(tester);
    expect(find.text('Remove from playlist'), findsNothing);
  });

  testWidgets('"Remove from playlist" closes with RemoveOption', (
    tester,
  ) async {
    await openSheet(tester, canRemove: true);
    await tester.tap(find.text('Remove from playlist'));
    await tester.pumpAndSettle();

    expect(chosen, isA<RemoveOption>());
  });

  testWidgets('dismissing returns null', (tester) async {
    await openSheet(tester);

    await tester.tapAt(const Offset(10, 10)); // Outside the sheet.
    await tester.pumpAndSettle();

    expect(chosen, isNull);
    expect(find.text('Add to queue'), findsNothing);
  });
}
