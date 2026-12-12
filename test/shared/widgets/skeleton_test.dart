import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/shared/widgets/skeleton.dart';

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(disableAnimations: disableAnimations),
            child: Scaffold(body: SingleChildScrollView(child: child)),
          ),
        ),
      ),
    );
  }

  testWidgets('a track list skeleton has one row per track', (tester) async {
    await pump(tester, const SkeletonTrackList(count: 4));

    // Cover + title + artist per row.
    expect(find.byType(SkeletonBox), findsNWidgets(4 * 3));
    // Pulses: the frame after the first one still has work to do.
    await tester.pump(Skeleton.pulse ~/ 2);
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('screen readers hear "Loading" once, not the blocks', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pump(tester, const SkeletonParagraph(lines: 3));

    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('no pulse when the system turns animations off', (
    tester,
  ) async {
    await pump(
      tester,
      const SkeletonParagraph(lines: 3),
      disableAnimations: true,
    );

    expect(tester.hasRunningAnimations, isFalse);
  });
}
