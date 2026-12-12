import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/engines/smart_playlist_planner.dart';
import 'package:playtier/domain/models/filter_criteria.dart';
import 'package:playtier/domain/models/smart_rule.dart';
import 'package:playtier/domain/models/track.dart';

final created = DateTime.utc(2026, 12, 10, 12);
final now = DateTime.utc(2026, 12, 11, 12);

Track song(
  String id, {
  List<String> artists = const ['a1'],
  DateTime? added,
  int hoursAfter = 1,
}) => Track(
  id: id,
  uri: 'spotify:track:$id',
  name: id,
  artistIds: artists,
  albumId: 'al',
  albumName: 'Album',
  duration: const Duration(minutes: 3),
  addedAt: added ?? created.add(Duration(hours: hoursAfter)),
);

SmartRule rule(String source, [FilterCriteria? criteria]) =>
    SmartRule(source: source, criteria: criteria ?? FilterCriteria.empty);

void main() {
  group('plan', () {
    test('only songs added after the last check (FR-17.3)', () {
      final plan = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.artist('a1')),
        tracks: [
          song('old', added: created.subtract(const Duration(days: 30))),
          song('at the check', added: created),
          song('new', hoursAfter: 2),
        ],
        checkedSince: created,
        now: now,
      );

      expect(plan.toAdd.map((t) => t.id), ['new']);
      expect(plan.checkedUpTo, created.add(const Duration(hours: 2)));
    });

    test('songs that do not match are checked but not added', () {
      final plan = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.artist('kendrick')),
        tracks: [
          song('other', artists: ['someone']),
          song('k', artists: ['kendrick', 'sza'], hoursAfter: 3),
        ],
        checkedSince: created,
        now: now,
      );

      expect(plan.toAdd.map((t) => t.id), ['k']);
      expect(plan.checkedUpTo, created.add(const Duration(hours: 3)));
    });

    test('nothing new: nothing to add and nothing checked', () {
      final plan = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.main),
        tracks: [song('old', added: created)],
        checkedSince: created,
        now: now,
      );
      expect(plan.toAdd, isEmpty);
      expect(plan.checkedUpTo, isNull);
    });

    test('songs without a date added are skipped', () {
      final plan = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.main),
        tracks: [
          const Track(
            id: 'local',
            uri: 'spotify:local:x',
            name: 'x',
            artistIds: [],
            albumId: '',
            albumName: '',
            duration: Duration.zero,
          ),
        ],
        checkedSince: created,
        now: now,
      );
      expect(plan.toAdd, isEmpty);
    });

    test('a genre rule waits for artists without genres yet (FR-2.5)', () {
      final tracks = [
        song('rock1', artists: ['known'], hoursAfter: 1),
        song('waiting', artists: ['new artist'], hoursAfter: 2),
        song('rock2', artists: ['known'], hoursAfter: 3),
      ];
      final genres = {
        'known': ['rock'],
      };

      final first = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.genre('rock')),
        tracks: tracks,
        checkedSince: created,
        now: now,
        genresByArtist: genres,
        pendingArtistIds: {'new artist'},
      );
      // rock2 waits too: adding it now and checking from rock1 later would
      // add it twice.
      expect(first.toAdd.map((t) => t.id), ['rock1']);
      expect(first.checkedUpTo, created.add(const Duration(hours: 1)));

      final second = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.genre('rock')),
        tracks: tracks,
        checkedSince: first.checkedUpTo,
        now: now,
        genresByArtist: {
          ...genres,
          'new artist': ['rock'],
        },
      );
      expect(second.toAdd.map((t) => t.id), ['waiting', 'rock2']);
    });

    test('a rule without genres does not wait for them', () {
      final plan = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.artist('new artist')),
        tracks: [
          song('s', artists: ['new artist']),
        ],
        checkedSince: created,
        now: now,
        pendingArtistIds: {'new artist'},
      );
      expect(plan.toAdd.map((t) => t.id), ['s']);
    });

    test('an artist waiting for days no longer holds the playlist', () {
      final plan = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.genre('rock')),
        tracks: [
          song('stuck', artists: ['new artist']),
        ],
        checkedSince: created,
        now: created.add(const Duration(days: 4)),
        pendingArtistIds: {'new artist'},
      );
      expect(plan.toAdd, isEmpty);
      expect(plan.checkedUpTo, isNotNull);
    });

    test('songs added at the same moment are decided together', () {
      final plan = SmartPlaylistPlanner.plan(
        rule: rule(SmartRule.genre('rock')),
        tracks: [
          song('ready', artists: ['known']),
          song('waiting', artists: ['new artist']),
        ],
        checkedSince: created,
        now: now,
        genresByArtist: {
          'known': ['rock'],
        },
        pendingArtistIds: {'new artist'},
      );
      expect(plan.toAdd, isEmpty);
      expect(plan.checkedUpTo, isNull);
    });
  });

  group('matches', () {
    final track = song('t', artists: ['a1', 'a2']);

    test('page: main, Liked, genre and artist', () {
      bool m(String source, {Map<String, int> levels = const {}}) =>
          SmartPlaylistPlanner.matches(
            track,
            rule(source),
            genresByArtist: {
              'a2': ['indie'],
            },
            levels: levels,
          );

      expect(m(SmartRule.main), isTrue);
      expect(m(SmartRule.liked), isFalse, reason: 'new songs are level 1');
      expect(m(SmartRule.liked, levels: {'t': 3}), isTrue);
      expect(m(SmartRule.genre('indie')), isTrue);
      expect(m(SmartRule.genre('rock')), isFalse);
      expect(m(SmartRule.artist('a2')), isTrue);
      expect(m(SmartRule.artist('a3')), isFalse);
    });

    test('filters narrow the page', () {
      expect(
        SmartPlaylistPlanner.matches(
          track,
          rule(SmartRule.artist('a1'), FilterCriteria(levels: {5})),
        ),
        isFalse,
      );
      expect(
        SmartPlaylistPlanner.matches(
          track,
          rule(SmartRule.artist('a1'), FilterCriteria(albumIds: {'al'})),
        ),
        isTrue,
      );
    });
  });
}
