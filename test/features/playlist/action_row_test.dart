import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/domain/models/shuffle_mode.dart';
import 'package:playtier/features/playlist/widgets/action_row.dart';

void main() {
  Future<void> pumpRow(
    WidgetTester tester, {
    ShuffleMode mode = ShuffleMode.byLevels,
    VoidCallback? onShuffle,
    ValueChanged<ShuffleMode>? onModeSelected,
    bool shuffling = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActionRow(
            onShuffle: onShuffle,
            shuffleMode: mode,
            shuffling: shuffling,
            onShuffleModeSelected: onModeSelected,
          ),
        ),
      ),
    );
  }

  testWidgets('a starting smart shuffle shows progress', (tester) async {
    await pumpRow(tester, mode: ShuffleMode.smart, shuffling: true);

    expect(find.text('Finding suggestions…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('the Shuffle button shows its mode (FR-4.8)', (tester) async {
    await pumpRow(tester);
    expect(find.text('Shuffle by levels'), findsOneWidget);

    await pumpRow(tester, mode: ShuffleMode.normal);
    expect(find.text('Shuffle'), findsOneWidget);
  });

  testWidgets('the menu picks another mode', (tester) async {
    ShuffleMode? picked;
    await pumpRow(tester, onShuffle: () {}, onModeSelected: (m) => picked = m);

    await tester.tap(find.byTooltip('Shuffle mode'));
    await tester.pumpAndSettle();
    // Tap the menu item itself, not its text: the text's center can fall
    // outside the item's hit area.
    await tester.tap(
      find.widgetWithText(
        CheckedPopupMenuItem<ShuffleMode>,
        'Shuffle: every song once',
      ),
    );
    await tester.pumpAndSettle();

    expect(picked, ShuffleMode.normal);
  });

  testWidgets('without a callback the menu is disabled', (tester) async {
    await pumpRow(tester);

    await tester.tap(find.byIcon(Icons.arrow_drop_down), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('Shuffle: every song once'), findsNothing);
  });
}
