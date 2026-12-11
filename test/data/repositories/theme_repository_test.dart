import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playtier/data/repositories/palette_import_exception.dart';
import 'package:playtier/data/repositories/theme_repository.dart';
import 'package:playtier/data/services/local/app_database.dart';
import 'package:playtier/data/services/local/file_service.dart';
import 'package:playtier/data/services/local/file_service_exception.dart';
import 'package:playtier/domain/models/palette.dart';
import 'package:playtier/domain/models/result.dart';

class MockFiles extends Mock implements FileService {}

const night = Palette(
  name: 'Night',
  seed: 0xFF12C66B,
  background: 0xFF0E1210,
  lyricsHighlight: 0xFF7CFFB2,
);

void main() {
  late AppDatabase db;
  late MockFiles files;
  late ThemeRepository repo;

  void pick(String? text, {String name = 'p.json'}) {
    when(
      () => files.pickJson(title: any(named: 'title')),
    ).thenAnswer((_) async => text == null ? null : (name: name, text: text));
  }

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    files = MockFiles();
    repo = ThemeRepository(db: db, files: files);
  });
  tearDown(() => db.close());

  group('importPalette', () {
    test('valid file is saved and returned', () async {
      pick(
        jsonEncode({
          'name': 'Night',
          'seed': '#12C66B',
          'overrides': {'background': '#0E1210', 'lyricsHighlight': '#7CFFB2'},
        }),
      );

      final result = await repo.importPalette();

      expect((result as Ok<Palette?>).value, night);
      expect(await repo.getImported(), [night]);
    });

    test('cancelled: Ok(null), nothing saved', () async {
      pick(null);
      expect((await repo.importPalette() as Ok<Palette?>).value, isNull);
      expect(await repo.getImported(), isEmpty);
    });

    test('same name replaces the imported palette', () async {
      pick('{"name": "Night", "seed": "#000000"}');
      await repo.importPalette();
      pick('{"name": "Night", "seed": "#FFFFFF"}');
      await repo.importPalette();

      expect(await repo.getImported(), [
        const Palette(name: 'Night', seed: 0xFFFFFFFF),
      ]);
    });

    test('invalid JSON is refused', () async {
      pick('{not json');
      final result = await repo.importPalette();

      expect(
        (result as Error).error,
        isA<PaletteImportException>().having((e) => e.errors, 'errors', [
          'The file is not valid JSON.',
        ]),
      );
    });

    test('validator errors are returned and nothing is saved', () async {
      pick('{"seed": "#FFFFFF", "overrides": {"background": "#FFFFFF"}}');
      final result = await repo.importPalette();

      final error = (result as Error).error as PaletteImportException;
      expect(error.errors, hasLength(2));
      expect(await repo.getImported(), isEmpty);
    });

    test('a reserved (built-in) name is refused', () async {
      pick('{"name": "Green", "seed": "#000000"}');
      final result = await repo.importPalette(reservedNames: {'Green'});

      expect((result as Error).error, isA<PaletteImportException>());
      expect(await repo.getImported(), isEmpty);
    });

    test('file errors are returned', () async {
      when(() => files.pickJson(title: any(named: 'title'))).thenThrow(
        const FileServiceException(FileErrorKind.tooLarge, 'Too large.'),
      );
      final result = await repo.importPalette();
      expect((result as Error).error, isA<FileServiceException>());
    });
  });

  group('exportPalette', () {
    test('saves the encoded palette with a slug file name', () async {
      Map<Symbol, dynamic>? args;
      when(
        () => files.saveJson(
          fileName: any(named: 'fileName'),
          json: any(named: 'json'),
          title: any(named: 'title'),
        ),
      ).thenAnswer((invocation) async {
        args = invocation.namedArguments;
        return '/home/me/p.json';
      });

      final result = await repo.exportPalette(night);

      expect((result as Ok<String?>).value, '/home/me/p.json');
      expect(args?[#fileName], 'playtier-palette-night');
      expect(jsonDecode(args?[#json] as String), {
        'name': 'Night',
        'version': 1,
        'seed': '#12C66B',
        'overrides': {'background': '#0E1210', 'lyricsHighlight': '#7CFFB2'},
      });
    });

    test('cancelled: Ok(null)', () async {
      when(
        () => files.saveJson(
          fileName: any(named: 'fileName'),
          json: any(named: 'json'),
          title: any(named: 'title'),
        ),
      ).thenAnswer((_) async => null);
      expect((await repo.exportPalette(night) as Ok<String?>).value, isNull);
    });
  });

  test('deleteImported removes the palette', () async {
    pick('{"name": "Night", "seed": "#000000"}');
    await repo.importPalette();

    await repo.deleteImported('Night');
    expect(await repo.getImported(), isEmpty);
  });

  test('fileNameFor makes a safe slug', () {
    expect(
      ThemeRepository.fileNameFor('Emerald Night'),
      'playtier-palette-emerald-night',
    );
    expect(
      ThemeRepository.fileNameFor('  Café / Noche!! '),
      'playtier-palette-caf-noche',
    );
    expect(ThemeRepository.fileNameFor('¡¡!!'), 'playtier-palette');
  });
}
