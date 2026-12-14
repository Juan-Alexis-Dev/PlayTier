import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/models/shuffle_mode.dart';

/// Four Shuffle modes (FR-4.8, FR-19): simple or by levels, each with or
/// without Discover suggestions.
void main() {
  test('which modes add suggestions and which use levels', () {
    expect(
      [
        for (final m in ShuffleMode.values)
          if (m.isSmart) m,
      ],
      [ShuffleMode.smartSimple, ShuffleMode.smart],
    );
    expect(
      [
        for (final m in ShuffleMode.values)
          if (m.usesLevels) m,
      ],
      [ShuffleMode.byLevels, ShuffleMode.smart],
    );
  });

  test('without suggestions each smart mode keeps its base', () {
    expect(ShuffleMode.smartSimple.withoutSuggestions, ShuffleMode.normal);
    expect(ShuffleMode.smart.withoutSuggestions, ShuffleMode.byLevels);
    expect(ShuffleMode.normal.withoutSuggestions, ShuffleMode.normal);
  });
}
