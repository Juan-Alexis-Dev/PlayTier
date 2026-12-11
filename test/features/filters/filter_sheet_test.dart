import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/domain/models/track.dart';
import 'package:playtier/features/filters/filter_sheet.dart';
import 'package:playtier/features/filters/filter_view_model.dart';
import 'package:provider/provider.dart';

Track track(String id, String artist) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artistIds: [artist],
  albumId: 'al-$id',
  albumName: 'Album $id',
  duration: const Duration(minutes: 3),
);

void main() {
  Future<void> pumpSheet(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider(
            create: (_) => FilterViewModel(
              tracks: [track('1', 'sia'), track('2', 'muse')],
              genresByArtist: const {
                'sia': ['pop', 'synth-pop'],
                'muse': ['rock'],
              },
              artistNames: const {'sia': 'Sía', 'muse': 'Muse'},
              levels: const {},
            ),
            child: const FilterSheet(),
          ),
        ),
      ),
    );
  }

  testWidgets('the search shows only matching values, by type (FR-5.7)', (
    tester,
  ) async {
    await pumpSheet(tester);
    expect(find.text('Like level'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'sia');
    await tester.pump();

    expect(find.text('Sía (1)'), findsOneWidget);
    expect(find.text('Muse (1)'), findsNothing);
    expect(find.text('Genres'), findsNothing);
    expect(find.text('Like level'), findsNothing);

    await tester.enterText(find.byType(TextField), 'pop');
    await tester.pump();
    expect(find.text('pop (1)'), findsOneWidget);
    expect(find.text('synth-pop (1)'), findsOneWidget);
    expect(find.text('rock (1)'), findsNothing);
  });

  testWidgets('no match says so; clearing shows everything again', (
    tester,
  ) async {
    await pumpSheet(tester);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.textContaining('No genre, artist or album'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(find.text('Muse (1)'), findsOneWidget);
    expect(find.text('Like level'), findsOneWidget);
  });
}
