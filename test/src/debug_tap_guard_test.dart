import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/testing.dart';

import '../helpers/fakes.dart';

void main() {
  late FakeClock clock;
  late KitoAppReview review;

  Future<void> pumpApp(WidgetTester tester, {VoidCallback? onTap}) async {
    clock = FakeClock(DateTime.utc(2026));
    review = KitoAppReview.forTesting();
    await review.init(
      store: MemoryStore(),
      engine: FakeReviewEngine(),
      clock: clock,
    );
    await tester.pumpWidget(
      GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque),
    );
  }

  Matcher warning() => isFlutterError.having(
    (e) => '$e',
    'message',
    allOf(contains('less than a second'), contains('openStoreListing()')),
  );

  testWidgets('reports a request made by a button', (tester) async {
    ReviewOutcome? outcome;
    await pumpApp(
      tester,
      onTap: () async => outcome = await review.requestIfEligible(),
    );

    await tester.tap(find.byType(GestureDetector));
    await tester.pump();

    expect(tester.takeException(), warning());
    // It only warns: the call carries on.
    expect(outcome, isA<ReviewNotEligible>());
  });

  testWidgets('reports a request until a second after the tap', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(GestureDetector));

    clock.advance(const Duration(milliseconds: 999));
    await review.requestIfEligible();
    expect(tester.takeException(), warning());

    clock.advance(const Duration(milliseconds: 1));
    await review.requestIfEligible();
    expect(tester.takeException(), isNull);
  });

  testWidgets('accepts a request without a tap, or after a scroll', (
    tester,
  ) async {
    await pumpApp(tester);
    await review.requestIfEligible();
    expect(tester.takeException(), isNull);

    await tester.drag(find.byType(GestureDetector), const Offset(0, -200));
    await review.requestIfEligible();
    expect(tester.takeException(), isNull);
  });

  testWidgets('accepts a request after a cancelled touch', (tester) async {
    await pumpApp(tester);
    final gesture = await tester.startGesture(const Offset(50, 50));
    await gesture.cancel();

    await review.requestIfEligible();
    expect(tester.takeException(), isNull);
  });
}
