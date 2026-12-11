import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/shared/widgets/empty_state.dart';
import 'package:playtier/shared/widgets/error_view.dart';
import 'package:playtier/shared/widgets/loading_view.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) {
    return tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  }

  group('ErrorView', () {
    testWidgets('shows the message without buttons by default', (tester) async {
      await pump(tester, const ErrorView(message: 'No connection.'));

      expect(find.text('No connection.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('Retry and the second action call their callbacks', (
      tester,
    ) async {
      var retries = 0;
      var actions = 0;
      await pump(
        tester,
        ErrorView(
          message: 'No device.',
          onRetry: () => retries++,
          actionLabel: 'Open Spotify',
          onAction: () => actions++,
        ),
      );

      await tester.tap(find.text('Retry'));
      await tester.tap(find.text('Open Spotify'));

      expect(retries, 1);
      expect(actions, 1);
    });

    testWidgets('an action label without a callback shows no button', (
      tester,
    ) async {
      await pump(
        tester,
        const ErrorView(message: 'x', actionLabel: 'Open Spotify'),
      );

      expect(find.text('Open Spotify'), findsNothing);
    });
  });

  group('EmptyState', () {
    testWidgets('optional action button', (tester) async {
      var taps = 0;
      await pump(
        tester,
        EmptyState(
          icon: Icons.filter_alt_off,
          message: 'No tracks match these filters.',
          actionLabel: 'Clear filters',
          onAction: () => taps++,
        ),
      );

      await tester.tap(find.text('Clear filters'));
      expect(taps, 1);
    });

    testWidgets('no button without an action', (tester) async {
      await pump(
        tester,
        const EmptyState(icon: Icons.search_off, message: 'No results.'),
      );

      expect(find.byType(OutlinedButton), findsNothing);
    });
  });

  testWidgets('LoadingView shows a spinner and the optional message', (
    tester,
  ) async {
    await pump(tester, const LoadingView(message: 'Syncing…'));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Syncing…'), findsOneWidget);
  });
}
