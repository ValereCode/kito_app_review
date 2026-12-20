import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/src/rules/evaluate_rules.dart';

void main() {
  final now = DateTime.utc(2026, 6, 15, 12);
  const tick = Duration(microseconds: 1);

  // By default, every rule is exactly at its limit and allows the request.
  List<IneligibilityReason> evaluate({
    int launchCount = 5,
    int significantEvents = 3,
    Duration sinceInstall = const Duration(days: 3),
    Duration? sinceLastRequest = const Duration(days: 30),
    Map<String, int> requestsByVersion = const {'1.0.0': 1},
    int totalRequests = 3,
    Duration? suppressedFor = Duration.zero,
    bool requestedThisSession = false,
  }) => evaluateRules(
    rules: const ReviewRules(),
    state: ReviewState(
      launchCount: launchCount,
      significantEvents: significantEvents,
      lastRequestAt: sinceLastRequest == null
          ? null
          : now.subtract(sinceLastRequest),
      requestsByVersion: requestsByVersion,
      totalRequests: totalRequests,
      suppressedUntil: suppressedFor == null ? null : now.add(suppressedFor),
    ),
    now: now,
    installedAt: now.subtract(sinceInstall),
    version: '2.0.0',
    requestedThisSession: requestedThisSession,
  );

  test('allows a request when every rule is exactly at its limit', () {
    expect(evaluate(), isEmpty);
  });

  test('allows a first request, without any date to compare', () {
    expect(
      evaluate(
        sinceLastRequest: null,
        suppressedFor: null,
        requestsByVersion: {},
        totalRequests: 0,
      ),
      isEmpty,
    );
  });

  group('refuses just beyond the limit of', () {
    final refusals = <IneligibilityReason, List<IneligibilityReason>>{
      IneligibilityReason.suppressed: evaluate(suppressedFor: tick),
      IneligibilityReason.alreadyRequestedThisSession: evaluate(
        requestedThisSession: true,
      ),
      IneligibilityReason.tooFewLaunches: evaluate(launchCount: 4),
      IneligibilityReason.tooFewDaysSinceInstall: evaluate(
        sinceInstall: const Duration(days: 3) - tick,
      ),
      IneligibilityReason.tooFewSignificantEvents: evaluate(
        significantEvents: 2,
      ),
      IneligibilityReason.cooldownActive: evaluate(
        sinceLastRequest: const Duration(days: 30) - tick,
      ),
      IneligibilityReason.versionCapReached: evaluate(
        requestsByVersion: {'2.0.0': 1},
      ),
      IneligibilityReason.totalCapReached: evaluate(totalRequests: 4),
    };

    for (final MapEntry(key: reason, value: reasons) in refusals.entries) {
      test(reason.name, () => expect(reasons, [reason]));
    }

    test('every rule of the spec', () {
      // `notInitialized` belongs to the facade: there is no state to check.
      expect({
        ...refusals.keys,
        IneligibilityReason.notInitialized,
      }, IneligibilityReason.values.toSet());
    });
  });

  test('gives every reason, in the order of the spec', () {
    expect(
      evaluate(
        launchCount: 0,
        significantEvents: 0,
        sinceInstall: Duration.zero,
        sinceLastRequest: Duration.zero,
        requestsByVersion: {'2.0.0': 1},
        totalRequests: 4,
        suppressedFor: tick,
        requestedThisSession: true,
      ),
      [
        IneligibilityReason.suppressed,
        IneligibilityReason.alreadyRequestedThisSession,
        IneligibilityReason.tooFewLaunches,
        IneligibilityReason.tooFewDaysSinceInstall,
        IneligibilityReason.tooFewSignificantEvents,
        IneligibilityReason.cooldownActive,
        IneligibilityReason.versionCapReached,
        IneligibilityReason.totalCapReached,
      ],
    );
  });

  test('the reasons cannot be changed', () {
    expect(
      () => evaluate().add(IneligibilityReason.suppressed),
      throwsUnsupportedError,
    );
  });
}
