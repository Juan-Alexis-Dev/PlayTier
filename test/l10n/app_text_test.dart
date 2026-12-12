import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:playtier/domain/models/discover_mode.dart';
import 'package:playtier/l10n/app_text.dart';
import 'package:playtier/l10n/discover_mode_text.dart';
import 'package:playtier/l10n/l10n.dart';
import 'package:playtier/shared/error_message.dart';

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final es = lookupAppLocalizations(const Locale('es'));

  tearDown(() => AppText.use(en));

  test('AppText is English by default and follows the chosen language', () {
    expect(networkText, startsWith('Could not reach the server.'));

    AppText.use(es);
    expect(networkText, startsWith('No se pudo conectar con el servidor.'));
    expect(rateLimitedText('Spotify'), startsWith('Spotify está limitando'));
  });

  test('English Discover texts match the domain enum', () {
    for (final mode in DiscoverMode.values) {
      expect(mode.titleIn(en), mode.title);
      expect(mode.descriptionIn(en), mode.description);
    }
  });

  test('every Discover mode has a Spanish title', () {
    expect(DiscoverMode.toTry.titleIn(es), 'Música para probar');
    expect(
      {for (final mode in DiscoverMode.values) mode.titleIn(es)},
      hasLength(DiscoverMode.values.length),
    );
  });
}
