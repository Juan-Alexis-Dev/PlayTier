import 'package:flutter_test/flutter_test.dart';
import 'package:playtier/domain/models/rate_limited_exception.dart';
import 'package:playtier/domain/models/search_result.dart';
import 'package:playtier/shared/smart_shuffle_notice.dart';

void main() {
  test('says why a smart round has no suggestions', () {
    expect(smartShuffleNotice(null), isNull);
    expect(
      smartShuffleNotice((
        suggestions: const <SearchResult>[],
        wait: const Duration(seconds: 39, milliseconds: 500),
        error: null,
      )),
      'New suggestions in 40 s: this round has none.',
    );
    expect(
      smartShuffleNotice((
        suggestions: const <SearchResult>[],
        wait: null,
        error: null,
      )),
      'No suggestions found for this list: the round is by levels.',
    );
    expect(
      smartShuffleNotice((
        suggestions: const <SearchResult>[],
        wait: null,
        error: Exception('boom'),
      )),
      'Could not get suggestions: the round is by levels.',
    );
    expect(
      smartShuffleNotice((
        suggestions: const <SearchResult>[],
        wait: null,
        error: const RateLimitedException('ListenBrainz'),
      )),
      contains('ListenBrainz'),
    );
  });
}
