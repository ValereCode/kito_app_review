import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/src/state/review_state_changes.dart';

void main() {
  final day1 = DateTime.utc(2026);
  final day2 = DateTime.utc(2026, 1, 2);

  test('a launch is counted and keeps the first date', () {
    final first = const ReviewState().launched(at: day1, version: '1');
    expect(
      first,
      ReviewState(launchCount: 1, firstSeenAt: day1, lastVersion: '1'),
    );

    expect(
      first.launched(at: day2, version: '2'),
      ReviewState(launchCount: 2, firstSeenAt: day1, lastVersion: '2'),
    );
  });

  test('a new version changes no other counter', () {
    final state = ReviewState(
      launchCount: 9,
      significantEvents: 2,
      lastRequestAt: day1,
      totalRequests: 1,
      requestsByVersion: const {'1': 1},
      lastVersion: '1',
      firstSeenAt: day1,
    );

    final updated = state.launched(at: day2, version: '2');

    expect(updated.significantEvents, 2);
    expect(updated.lastRequestAt, day1);
    expect(updated.totalRequests, 1);
    expect(updated.requestsByVersion, {'1': 1});
  });

  test('a request is counted and starts the events over', () {
    final state = const ReviewState().withEvent().withEvent();
    expect(state.significantEvents, 2);

    final requested = state
        .requested(at: day1, version: '1')
        .requested(at: day2, version: '1')
        .requested(at: day2, version: '2');

    expect(
      requested,
      ReviewState(
        lastRequestAt: day2,
        totalRequests: 3,
        requestsByVersion: const {'1': 2, '2': 1},
      ),
    );
  });

  test('a failed request leaves no trace, but keeps newer events', () {
    final before = const ReviewState().withEvent().withEvent();
    final requested = before.requested(at: day1, version: '1');

    expect(requested.withoutRequest(before), before);
    expect(
      requested.withEvent().withoutRequest(before),
      const ReviewState(significantEvents: 3),
    );
  });

  test('the longest pause wins', () {
    final paused = const ReviewState().suppressed(until: day2);
    expect(paused.suppressedUntil, day2);

    expect(paused.suppressed(until: day1), paused);
    final day3 = day2.add(const Duration(days: 1));
    expect(paused.suppressed(until: day3).suppressedUntil, day3);
  });
}
