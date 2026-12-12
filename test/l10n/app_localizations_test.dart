import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/features/playlist/widgets/action_row.dart';
import 'package:playtier/l10n/l10n.dart';

/// Keys of an ARB file, without the `@` metadata.
Set<String> _keys(String path) {
  final json =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return {
    for (final key in json.keys)
      if (!key.startsWith('@')) key,
  };
}

void main() {
  test('English and Spanish have the same texts', () {
    final en = _keys('lib/l10n/app_en.arb');
    final es = _keys('lib/l10n/app_es.arb');

    expect(es.difference(en), isEmpty, reason: 'only in Spanish');
    expect(en.difference(es), isEmpty, reason: 'missing in Spanish');
  });

  test('plurals', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final es = lookupAppLocalizations(const Locale('es'));

    expect(en.trackCount(1), '1 track');
    expect(en.trackCount(2000), '2000 tracks');
    expect(es.trackCount(1), '1 canción');
    expect(es.trackCount(3), '3 canciones');
  });

  Future<void> pumpRow(WidgetTester tester, Locale? locale) {
    return tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: ActionRow(onPlay: () {}, onShuffle: () {}),
        ),
      ),
    );
  }

  testWidgets('widgets show the chosen language', (tester) async {
    await pumpRow(tester, const Locale('es'));
    expect(find.text('Reproducir'), findsOneWidget);
    expect(find.text('Aleatorio por niveles'), findsOneWidget);

    await pumpRow(tester, const Locale('en'));
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('without the delegates, widgets fall back to English', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActionRow(onPlay: () {}, onShuffle: () {}),
        ),
      ),
    );
    expect(find.text('Play'), findsOneWidget);
  });
}
