import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/shared/widgets/now_playing_indicator.dart';

void main() {
  // The bars repeat forever while playing: use pump(), never
  // pumpAndSettle(), in these tests.
  Future<void> pumpIndicator(
    WidgetTester tester, {
    required bool playing,
    bool reduceMotion = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Scaffold(
            body: Center(child: NowPlayingIndicator(playing: playing)),
          ),
        ),
      ),
    );
  }

  testWidgets('the bars move while playing', (tester) async {
    await pumpIndicator(tester, playing: true);

    expect(tester.hasRunningAnimations, isTrue);
    expect(find.bySemanticsLabel(RegExp('Now playing')), findsWidgets);
  });

  testWidgets('the bars stop when paused', (tester) async {
    await pumpIndicator(tester, playing: true);
    await pumpIndicator(tester, playing: false);
    await tester.pump();

    expect(tester.hasRunningAnimations, isFalse);
    expect(find.bySemanticsLabel(RegExp('Paused')), findsWidgets);
  });

  testWidgets('no movement when the system asks to reduce motion', (
    tester,
  ) async {
    await pumpIndicator(tester, playing: true, reduceMotion: true);

    expect(tester.hasRunningAnimations, isFalse);
    expect(find.bySemanticsLabel(RegExp('Now playing')), findsWidgets);
  });
}
