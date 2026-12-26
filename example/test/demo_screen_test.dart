import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/testing.dart';
import 'package:kito_app_review_example/demo_screen.dart';
import 'package:kito_app_review_example/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late FakeReviewEngine engine;
  late FakeReviewClock clock;
  late KitoAppReview review;

  Future<void> pumpDemo(WidgetTester tester, {ReviewState? saved}) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    engine = FakeReviewEngine();
    clock = FakeReviewClock(DateTime.utc(2026, 6, 15));
    review = KitoAppReview.forTesting();
    await review.init(
      rules: demoRules,
      store: MemoryReviewStateStore(saved),
      engine: engine,
      clock: clock,
    );
    await tester.pumpWidget(
      DemoApp(
        home: DemoScreen(review: review, now: () => DateTime(2026, 1, 1, 9)),
      ),
    );
  }

  /// Taps export and lets the fake export finish, as the clock moves on.
  Future<void> export(WidgetTester tester) async {
    await tester.tap(find.text('Exporter une photo'));
    await tester.pump();
    clock.advance(exportDuration);
    await tester.pump(exportDuration);
    await tester.pump();
  }

  int requests() =>
      engine.calls.where((c) => c == ReviewEngineCall.requestReview).length;

  testWidgets('asks after the second export, not on a tap', (tester) async {
    // A second launch: `init()` counted it.
    await pumpDemo(tester, saved: const ReviewState(launchCount: 1));
    expect(find.text('Pas éligible :'), findsOneWidget);
    expect(find.text('• pas assez d’événements significatifs'), findsOneWidget);

    await export(tester);
    expect(requests(), 0);
    expect(find.text('Photos exportées : 1'), findsOneWidget);
    expect(find.textContaining('demande refusée'), findsOneWidget);

    await export(tester);
    expect(requests(), 1);
    expect(
      find.textContaining('demande envoyée au Play Store'),
      findsOneWidget,
    );
    // No debug error: the request did not follow a tap.
    expect(tester.takeException(), isNull);
  });

  testWidgets('the rate button opens the store listing only', (tester) async {
    await pumpDemo(tester);

    await tester.tap(find.text('Noter l’app'));
    await tester.pump();

    expect(engine.calls.last, ReviewEngineCall.openStoreListing);
    expect(requests(), 0);
  });

  testWidgets('the debug buttons change the state', (tester) async {
    await pumpDemo(tester);
    final events = find.text('Ajouter un événement');

    await tester.tap(events);
    await tester.pump();
    expect(review.state.significantEvents, 1);
    expect(find.textContaining('événement « debug »'), findsOneWidget);

    await tester.tap(find.text('Suspendre 1 jour'));
    await tester.pump();
    expect(find.text('• demandes suspendues'), findsOneWidget);

    await tester.tap(find.text('Tout réinitialiser'));
    await tester.pump();
    expect(review.state, const ReviewState());
    expect(find.text('• demandes suspendues'), findsNothing);
  });

  test('every reason and every event has a description', () {
    for (final reason in IneligibilityReason.values) {
      expect(describeReason(reason), isNotEmpty);
    }
    final events = <ReviewEvent>[
      const ReviewLaunchCounted(1),
      const ReviewSignificantEventLogged(null, 1),
      const ReviewRequestSent('1.0.0'),
      const ReviewRequestRefused([IneligibilityReason.suppressed]),
      for (final reason in ReviewUnavailableReason.values)
        ReviewRequestUnavailable(reason),
      ReviewErrorOccurred('boom', StackTrace.empty),
    ];
    final descriptions = events.map(describeEvent).toSet();
    expect(descriptions, hasLength(events.length));
    expect(descriptions.join(), isNot(contains('affichée')));
  });
}
