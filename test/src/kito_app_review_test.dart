import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/testing.dart';

void main() {
  final today = DateTime.utc(2026, 6, 15);

  // One launch short of being eligible: `init()` counts the missing one.
  final almostEligible = ReviewState(
    launchCount: 4,
    significantEvents: 3,
    firstSeenAt: DateTime.utc(2026),
    lastVersion: '1.0.0',
  );

  late FakeReviewEngine engine;
  late MemoryReviewStateStore store;
  late FakeReviewClock clock;
  late KitoAppReview review;
  late List<ReviewEvent> events;

  void create({bool isRelease = false}) {
    review = KitoAppReview.forTesting(isRelease: isRelease);
    events = [];
    final subscription = review.events.listen(events.add);
    addTearDown(subscription.cancel);
  }

  setUp(() {
    engine = FakeReviewEngine();
    store = MemoryReviewStateStore(almostEligible);
    clock = FakeReviewClock(today);
    create();
  });

  Future<void> init({
    ReviewRules rules = const ReviewRules(),
    ReviewDebug debug = const ReviewDebug(),
  }) => review.init(
    rules: rules,
    store: store,
    engine: engine,
    clock: clock,
    debug: debug,
  );

  /// Lets the events and the writes through.
  Future<void> settle() => pumpEventQueue();

  int requestCount() =>
      engine.calls.where((c) => c == ReviewEngineCall.requestReview).length;

  Matcher refusedFor(List<IneligibilityReason> reasons) =>
      isA<ReviewNotEligible>().having((o) => o.reasons, 'reasons', reasons);

  Matcher unavailableFor(ReviewUnavailableReason reason) =>
      isA<ReviewUnavailable>().having((o) => o.reason, 'reason', reason);

  group('init', () {
    test('counts a launch and saves it', () async {
      store.saved = null;

      await init();
      await settle();

      final expected = ReviewState(
        launchCount: 1,
        firstSeenAt: today,
        lastVersion: '1.0.0',
      );
      expect(review.state, expected);
      expect(store.saved, expected);
      expect(events.single, isA<ReviewLaunchCounted>());
    });

    test('counts once per session, even when called twice at once', () async {
      await Future.wait([init(), init()]);
      await init(rules: const ReviewRules(minLaunches: 99));

      expect(review.state.launchCount, 5);
      expect(review.checkEligibility().isEligible, isTrue);
    });

    test('starts over from a corrupt state, without throwing', () async {
      const error = FormatException('corrupt');
      store.loadError = error;

      await init();
      await settle();

      expect(review.state.launchCount, 1);
      expect(store.saved, review.state);
      expect(
        events.first,
        isA<ReviewErrorOccurred>().having((e) => e.error, 'error', error),
      );
    });

    test('without app info, keeps the last version and install date', () async {
      engine.errors[ReviewEngineCall.getAppInfo] = Exception('no info');
      store.saved = ReviewState(
        launchCount: 4,
        significantEvents: 3,
        firstSeenAt: today.subtract(const Duration(days: 2)),
        requestsByVersion: const {'0.9.0': 1},
        lastVersion: '0.9.0',
      );

      await init();

      expect(review.checkEligibility().reasons, [
        IneligibilityReason.tooFewDaysSinceInstall,
        IneligibilityReason.versionCapReached,
      ]);
    });

    test('names an app without a version name by its version code', () async {
      engine.appInfo = AppInfo(
        versionName: '',
        versionCode: 42,
        firstInstallTime: DateTime.utc(2026),
        installerPackage: null,
      );

      await init();

      expect(review.state.lastVersion, '42');
    });

    test('carries on when nothing can be saved', () async {
      store.saveError = Exception('disk full');

      await init();
      review.logEvent();
      await settle();

      expect(review.state.significantEvents, 4);
      expect(events.whereType<ReviewErrorOccurred>(), hasLength(2));
    });
  });

  group('logEvent', () {
    test('counts at once and reports the name', () async {
      await init();

      review
        ..logEvent('export_success')
        ..logEvent();

      expect(review.state.significantEvents, 5);
      await settle();
      expect(store.saved, review.state);
      expect(
        events.whereType<ReviewSignificantEventLogged>().map(
          (e) => (e.name, e.count),
        ),
        [('export_success', 4), (null, 5)],
      );
    });

    test('waits for an init in progress', () async {
      final initialization = init();
      review.logEvent();
      final outcome = review.requestIfEligible();
      await initialization;
      await outcome;
      await settle();

      expect(
        events.map((e) => e.runtimeType),
        containsAllInOrder([
          ReviewLaunchCounted,
          ReviewSignificantEventLogged,
          ReviewRequestSent,
        ]),
      );
    });

    test('reports an error when init was never called', () async {
      review.logEvent();
      await settle();

      expect(
        events.single,
        isA<ReviewErrorOccurred>().having(
          (e) => e.error,
          'error',
          isStateError,
        ),
      );
      expect(review.state, const ReviewState());
    });
  });

  group('suppressFor', () {
    test('refuses requests until the pause ends', () async {
      await init();
      review.suppressFor(const Duration(days: 2));

      clock.advance(const Duration(days: 2) - const Duration(seconds: 1));
      expect(
        await review.requestIfEligible(),
        refusedFor([IneligibilityReason.suppressed]),
      );

      clock.advance(const Duration(seconds: 1));
      expect(await review.requestIfEligible(), isA<ReviewRequested>());
    });

    test('is remembered after a restart', () async {
      await init();
      review.suppressFor(const Duration(days: 2));
      await settle();

      create();
      await init();

      expect(review.checkEligibility().reasons, [
        IneligibilityReason.suppressed,
      ]);
    });
  });

  group('requestIfEligible', () {
    test('before init, is refused', () async {
      const reasons = [IneligibilityReason.notInitialized];

      expect(review.checkEligibility().reasons, reasons);
      expect(await review.requestIfEligible(), refusedFor(reasons));
      expect(engine.calls, isEmpty);
    });

    test('sends, counts and saves the request', () async {
      await init();

      expect(await review.requestIfEligible(), isA<ReviewRequested>());
      await settle();

      expect(review.state.significantEvents, 0);
      expect(review.state.lastRequestAt, today);
      expect(review.state.totalRequests, 1);
      expect(review.state.requestsByVersion, {'1.0.0': 1});
      expect(store.saved, review.state);
      expect(
        events.last,
        isA<ReviewRequestSent>().having((e) => e.version, 'version', '1.0.0'),
      );
    });

    test('is refused by the rules, without calling the store', () async {
      store.saved = null;
      await init();
      final callsBefore = [...engine.calls];

      const reasons = [
        IneligibilityReason.tooFewLaunches,
        IneligibilityReason.tooFewSignificantEvents,
      ];
      expect(await review.requestIfEligible(), refusedFor(reasons));
      await settle();

      expect(engine.calls, callsBefore);
      expect(
        events.last,
        isA<ReviewRequestRefused>().having((e) => e.reasons, 'r', reasons),
      );
    });

    test('sends one request per session at most', () async {
      const rules = ReviewRules(
        minSignificantEvents: 0,
        cooldown: Duration.zero,
        maxRequestsPerVersion: 9,
      );
      await init(rules: rules);
      await review.requestIfEligible();

      expect(
        await review.requestIfEligible(),
        refusedFor([IneligibilityReason.alreadyRequestedThisSession]),
      );
      await settle();

      create();
      await init(rules: rules);
      expect(await review.requestIfEligible(), isA<ReviewRequested>());
    });

    test('called twice at once, sends a single request', () async {
      await init();

      final outcomes = await Future.wait([
        review.requestIfEligible(),
        review.requestIfEligible(),
      ]);

      expect(outcomes, everyElement(isA<ReviewRequested>()));
      expect(requestCount(), 1);
      expect(review.state.totalRequests, 1);
    });

    test('is already saved while the store is in front', () async {
      final blocked = _BlockedEngine();
      await review.init(store: store, engine: blocked, clock: clock);

      unawaited(review.requestIfEligible());
      await settle();

      // The app may be closed now: the request must not be forgotten.
      expect(blocked.calls.last, ReviewEngineCall.requestReview);
      expect(store.saved?.totalRequests, 1);
      expect(store.saved?.lastRequestAt, today);
    });

    test('tells why the store is unavailable', () async {
      final installers = {
        'com.android.vending': ReviewUnavailableReason.noStore,
        'com.other.store': ReviewUnavailableReason.notInstalledFromStore,
        null: ReviewUnavailableReason.notInstalledFromStore,
      };
      engine.available = false;

      for (final MapEntry(key: installer, value: reason)
          in installers.entries) {
        engine.appInfo = AppInfo(
          versionName: '1.0.0',
          versionCode: 1,
          firstInstallTime: DateTime.utc(2026),
          installerPackage: installer,
        );
        store.saved = almostEligible;
        create();
        await init();

        expect(await review.requestIfEligible(), unavailableFor(reason));
        await settle();
        expect(
          events.last,
          isA<ReviewRequestUnavailable>().having((e) => e.reason, 'r', reason),
        );
        expect(review.state.totalRequests, 0);
      }
      expect(requestCount(), 0);
    });

    test('a failed request does not count and can be retried', () async {
      await init();
      final before = review.state;
      final failures = <Object, Matcher>{
        const ReviewEngineException(ReviewEngineErrorCode.noActivity):
            unavailableFor(ReviewUnavailableReason.noActivity),
        for (final code in ReviewEngineErrorCode.values)
          if (code != ReviewEngineErrorCode.noActivity)
            ReviewEngineException(code): isA<ReviewFailed>(),
        StateError('anything else'): isA<ReviewFailed>(),
      };

      for (final MapEntry(key: error, value: matcher) in failures.entries) {
        engine.errors[ReviewEngineCall.requestReview] = error;
        expect(await review.requestIfEligible(), matcher, reason: '$error');
        expect(review.state, before);
      }
      await settle();
      expect(store.saved, before);

      engine.errors.clear();
      expect(await review.requestIfEligible(), isA<ReviewRequested>());
    });

    test('never throws when the store check fails', () async {
      final error = Exception('boom');
      engine.errors[ReviewEngineCall.isAvailable] = error;
      await init();

      expect(
        await review.requestIfEligible(),
        isA<ReviewFailed>().having((o) => o.error, 'error', error),
      );
      await settle();
      expect(events.last, isA<ReviewErrorOccurred>());
    });

    test('a new version gets its own cap, after the cooldown', () async {
      await init();
      await review.requestIfEligible();
      await settle();

      engine.appInfo = AppInfo(
        versionName: '2.0.0',
        versionCode: 2,
        firstInstallTime: DateTime.utc(2026),
        installerPackage: 'com.android.vending',
      );
      create();
      await init(rules: const ReviewRules(minSignificantEvents: 0));
      expect(review.checkEligibility().reasons, [
        IneligibilityReason.cooldownActive,
      ]);

      clock.advance(const Duration(days: 30));
      expect(await review.requestIfEligible(), isA<ReviewRequested>());
      expect(review.state.requestsByVersion, {'1.0.0': 1, '2.0.0': 1});
    });
  });

  group('openStoreListing', () {
    test('works before init and gives the answer of the engine', () async {
      // The default engine has no platform here: it fails without throwing.
      expect(await review.openStoreListing(), isFalse);

      await init();
      expect(await review.openStoreListing(), isTrue);
      engine.storeListingOpens = false;
      expect(await review.openStoreListing(), isFalse);
    });

    test('never throws', () async {
      engine.errors[ReviewEngineCall.openStoreListing] = Exception('boom');
      await init();

      expect(await review.openStoreListing(), isFalse);
      await settle();
      expect(events.last, isA<ReviewErrorOccurred>());
    });
  });

  test('reset forgets everything, saved state included', () async {
    await init();
    await review.requestIfEligible();

    await review.reset();

    expect(review.state, const ReviewState());
    expect(store.saved, isNull);
    expect(
      review.checkEligibility().reasons,
      isNot(contains(IneligibilityReason.alreadyRequestedThisSession)),
    );
  });

  group('debug mode', () {
    const debug = ReviewDebug(forceEligible: true);

    test('forceEligible ignores the rules but still shows them', () async {
      store.saved = null;
      await init(debug: debug);

      final eligibility = review.checkEligibility();
      expect(eligibility.isEligible, isTrue);
      expect(eligibility.reasons, contains(IneligibilityReason.tooFewLaunches));
      expect(await review.requestIfEligible(), isA<ReviewRequested>());
    });

    test('forceEligible does nothing in release', () async {
      create(isRelease: true);
      store.saved = null;
      await init(debug: debug);

      expect(review.checkEligibility().isEligible, isFalse);
      expect(await review.requestIfEligible(), isA<ReviewNotEligible>());
      expect(requestCount(), 0);
    });

    test('logToConsole writes every event, only when asked', () async {
      final lines = <String?>[];
      final original = debugPrint;
      debugPrint = (message, {wrapWidth}) => lines.add(message);
      addTearDown(() => debugPrint = original);

      await init();
      await settle();
      expect(lines, isEmpty);

      create();
      await init(debug: const ReviewDebug(logToConsole: true));
      review.logEvent('export');
      expect(lines, [
        '[kito_app_review] ReviewLaunchCounted(6)',
        '[kito_app_review] ReviewSignificantEventLogged(export, 4)',
      ]);
    });
  });

  test('the shared instance works without any argument or platform', () async {
    final review = KitoAppReview.instance;
    expect(KitoAppReview.instance, same(review));

    await review.init();

    expect(review.state.launchCount, 1);
    expect(await review.requestIfEligible(), isA<ReviewNotEligible>());
  });
}

/// An engine whose review flow never ends.
class _BlockedEngine extends FakeReviewEngine {
  @override
  Future<void> requestReview() {
    calls.add(ReviewEngineCall.requestReview);
    return Completer<void>().future;
  }
}
