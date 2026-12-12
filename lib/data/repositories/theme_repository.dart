import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/engines/palette_validator.dart';
import '../../domain/models/palette.dart';
import '../../domain/models/result.dart';
import '../services/local/app_database.dart';
import '../services/local/file_service.dart';
import 'palette_import_exception.dart';
import '../../l10n/app_text.dart';

/// Built-in and imported palettes; import/export of palette files
/// (FR-15.4, FR-15.5). Imported palettes live in the `palettes` table.
///
/// Errors: [PaletteImportException] for a refused file, or the
/// `FileServiceException` / database error that happened.
class ThemeRepository {
  ThemeRepository({required this._db, required this._files});

  final AppDatabase _db;
  final FileService _files;

  /// Imported palettes, by name.
  Future<List<Palette>> getImported() async {
    final rows = await (_db.select(
      _db.palettes,
    )..orderBy([(p) => OrderingTerm.asc(p.name)])).get();
    return [
      for (final row in rows)
        Palette(
          name: row.name,
          seed: row.seed,
          background: row.background,
          surface: row.surface,
          lyricsHighlight: row.lyricsHighlight,
        ),
    ];
  }

  /// Asks for a palette file, validates it and saves it. An imported
  /// palette with the same name is replaced; names in [reservedNames]
  /// (the built-in palettes) are refused. Ok(null) when cancelled.
  Future<Result<Palette?>> importPalette({
    Set<String> reservedNames = const {},
  }) async {
    try {
      final file = await _files.pickJson(
        title: AppText.current.paletteImport,
      );
      if (file == null) return const Result.ok(null);

      final Object? json;
      try {
        json = jsonDecode(file.text);
      } on FormatException {
        return Result.error(
          PaletteImportException([AppText.current.paletteNotJson]),
        );
      }
      final check = PaletteValidator.validate(json);
      final palette = check.palette;
      if (palette == null) {
        return Result.error(PaletteImportException(check.errors));
      }
      if (reservedNames.contains(palette.name)) {
        return Result.error(
          PaletteImportException([
            AppText.current.paletteBuiltInName(palette.name),
          ]),
        );
      }

      await _db
          .into(_db.palettes)
          .insertOnConflictUpdate(
            PalettesCompanion.insert(
              name: palette.name,
              seed: palette.seed,
              background: Value(palette.background),
              surface: Value(palette.surface),
              lyricsHighlight: Value(palette.lyricsHighlight),
            ),
          );
      return Result.ok(palette);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Saves [palette] as a JSON file. Ok(where) or Ok(null) when cancelled.
  Future<Result<String?>> exportPalette(Palette palette) async {
    try {
      final json = const JsonEncoder.withIndent('  ')
          .convert(PaletteValidator.encode(palette));
      final saved = await _files.saveJson(
        title: AppText.current.paletteExport,
        fileName: fileNameFor(palette.name),
        json: '$json\n',
      );
      return Result.ok(saved);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// Deletes an imported palette. Built-in palettes are not in the table.
  Future<Result<void>> deleteImported(String name) async {
    try {
      await (_db.delete(_db.palettes)..where((p) => p.name.equals(name))).go();
      return const Result.ok(null);
    } on Exception catch (e) {
      return Result.error(e);
    }
  }

  /// "Emerald Night" → `playtier-palette-emerald-night`.
  static String fileNameFor(String name) {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'playtier-palette' : 'playtier-palette-$slug';
  }
}
