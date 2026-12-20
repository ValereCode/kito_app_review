import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

void main() {
  ReviewState full({
    int launchCount = 7,
    int significantEvents = 2,
    DateTime? firstSeenAt,
    DateTime? lastRequestAt,
    int totalRequests = 3,
    Map<String, int>? requestsByVersion,
    String? lastVersion = '2.0.0',
    DateTime? suppressedUntil,
  }) => ReviewState(
    launchCount: launchCount,
    significantEvents: significantEvents,
    firstSeenAt: firstSeenAt ?? DateTime.utc(2026),
    lastRequestAt: lastRequestAt ?? DateTime.utc(2026, 2, 3, 4, 5, 6, 7, 8),
    totalRequests: totalRequests,
    requestsByVersion: requestsByVersion ?? {'1.0.0': 1, '2.0.0': 2},
    lastVersion: lastVersion,
    suppressedUntil: suppressedUntil ?? DateTime.utc(2026, 3),
  );

  Map<String, Object?> throughText(ReviewState state) =>
      jsonDecode(jsonEncode(state)) as Map<String, Object?>;

  test('survives a trip through JSON, full or empty', () {
    for (final state in [full(), const ReviewState()]) {
      expect(ReviewState.fromJson(throughText(state)), state);
    }
  });

  test('saves dates in UTC', () {
    final local = DateTime(2026, 5, 6, 7);
    final read = ReviewState.fromJson(
      throughText(ReviewState(firstSeenAt: local)),
    );

    expect(read.firstSeenAt, local.toUtc());
  });

  group('refuses JSON with a wrong', () {
    final wrongValues = <String, List<Object?>>{
      'launchCount': [null, '1', 1.5, -1],
      'significantEvents': [null, -1],
      'totalRequests': [null, -1],
      'requestsByVersion': [
        null,
        3,
        {'1.0.0': 'one'},
        {'1.0.0': -1},
      ],
      'firstSeenAt': [12, 'yesterday'],
      'lastRequestAt': [12, 'yesterday'],
      'suppressedUntil': [12, 'yesterday'],
      'lastVersion': [2],
    };

    for (final MapEntry(:key, value: values) in wrongValues.entries) {
      test(key, () {
        for (final value in values) {
          final json = jsonEncode({...full().toJson(), key: value});
          expect(
            () =>
                ReviewState.fromJson(jsonDecode(json) as Map<String, Object?>),
            throwsFormatException,
            reason: '$key: $value',
          );
        }
      });
    }

    test('key of every field', () {
      expect(wrongValues.keys, unorderedEquals(full().toJson().keys));
    });
  });

  test('equality covers every field', () {
    final state = full();
    expect(state, full(requestsByVersion: {'2.0.0': 2, '1.0.0': 1}));
    expect(
      state.hashCode,
      full(requestsByVersion: {'2.0.0': 2, '1.0.0': 1}).hashCode,
    );

    final others = [
      full(launchCount: 1),
      full(significantEvents: 1),
      full(firstSeenAt: DateTime.utc(2020)),
      full(lastRequestAt: DateTime.utc(2020)),
      full(totalRequests: 1),
      full(requestsByVersion: {'1.0.0': 1}),
      full(lastVersion: null),
      full(suppressedUntil: DateTime.utc(2020)),
    ];
    for (final other in others) {
      expect(other, isNot(state));
    }
  });

  test('toString shows the values', () {
    expect(full().toString(), contains('launchCount: 7'));
  });
}
