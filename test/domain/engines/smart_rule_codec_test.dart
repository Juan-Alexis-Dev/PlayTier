import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/smart_rule_codec.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/smart_rule.dart';

void main() {
  final full = SmartRule(
    source: SmartRule.genre('rock'),
    criteria: FilterCriteria(
      genres: {'indie rock', 'alt rock'},
      artistIds: {'a2', 'a1'},
      albumIds: {'al1'},
      levels: {5, 4},
      yearFrom: 1990,
      yearTo: 1999,
      addedFrom: DateTime(2026, 1, 1),
      addedTo: DateTime(2026, 6, 30, 23, 59),
    ),
  );

  test('writes sorted lists and leaves out empty filters', () {
    expect(SmartRuleCodec.encode(full), {
      'source': 'genre:rock',
      'genres': ['alt rock', 'indie rock'],
      'artists': ['a1', 'a2'],
      'albums': ['al1'],
      'levels': [4, 5],
      'yearFrom': 1990,
      'yearTo': 1999,
      'addedFrom': '2026-01-01T00:00:00.000',
      'addedTo': '2026-06-30T23:59:00.000',
    });
    expect(
      SmartRuleCodec.encode(
        SmartRule(source: SmartRule.main, criteria: FilterCriteria.empty),
      ),
      {'source': 'main'},
    );
  });

  test('round-trips through the database text', () {
    expect(SmartRuleCodec.fromText(SmartRuleCodec.toText(full)), full);
  });

  test('every page of the main playlist is a valid source', () {
    for (final source in [
      SmartRule.main,
      SmartRule.liked,
      SmartRule.genre('hip hop'),
      SmartRule.artist('2YZyLoL8N0Wb9xBt1NhZWg'),
    ]) {
      expect(SmartRuleCodec.decode({'source': source})?.source, source);
    }
  });

  test('invalid rules are null', () {
    for (final json in <Object?>[
      null,
      'genre:rock',
      <String, dynamic>{},
      {'source': 'playlist:x'},
      {'source': 'genre:'},
      {
        'source': 'main',
        'levels': [6],
      },
      {'source': 'main', 'genres': 'rock'},
      {'source': 'main', 'yearFrom': 2000, 'yearTo': 1990},
      {'source': 'main', 'addedFrom': 'yesterday'},
    ]) {
      expect(SmartRuleCodec.decode(json), isNull, reason: '$json');
    }
    expect(SmartRuleCodec.fromText(null), isNull);
    expect(SmartRuleCodec.fromText('{oops'), isNull);
  });
}
