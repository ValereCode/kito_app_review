import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/testing.dart';
import 'package:kito_app_review_example/diagnostic_screen.dart';
import 'package:kito_app_review_example/main.dart';

void main() {
  Future<void> pumpScreen(WidgetTester tester, FakeReviewEngine engine) async {
    await tester.pumpWidget(
      DemoApp(
        home: DiagnosticScreen(
          engine: engine,
          now: () => DateTime(2026, 1, 1, 9, 5, 7),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pump();
  }

  testWidgets('warns developers and shows every value', (tester) async {
    final engine = FakeReviewEngine(
      available: false,
      appInfo: AppInfo(
        versionName: '1.2.3',
        versionCode: 42,
        firstInstallTime: DateTime(2025, 6, 7),
        installerPackage: null,
      ),
    );
    await pumpScreen(tester, engine);

    expect(find.textContaining('never trigger the review'), findsOneWidget);
    for (final value in ['false', '1.2.3', '42', '—']) {
      expect(find.text(value), findsOneWidget);
    }
    expect(find.textContaining('2025-06-07'), findsWidgets);
    expect(find.text('09:05:07  isAvailable → false'), findsOneWidget);
    // Nothing is sent to the store before a tap.
    expect(engine.calls, [
      ReviewEngineCall.isAvailable,
      ReviewEngineCall.getAppInfo,
    ]);
  });

  testWidgets('logs the result of each button', (tester) async {
    final engine = FakeReviewEngine();
    await pumpScreen(tester, engine);

    await tapButton(tester, 'Open the Play Store listing');
    expect(find.text('09:05:07  openStoreListing → true'), findsOneWidget);

    await tapButton(tester, 'Run the native flow (diagnostics)');
    expect(
      find.text(
        '09:05:07  requestReview → '
        'flow finished (card display unknown)',
      ),
      findsOneWidget,
    );
  });

  testWidgets('logs the error code of a failed call', (tester) async {
    final engine = FakeReviewEngine(
      errors: {
        ReviewEngineCall.requestReview: const ReviewEngineException(
          ReviewEngineErrorCode.reviewFlowFailed,
          'boom',
        ),
      },
    );
    await pumpScreen(tester, engine);

    await tapButton(tester, 'Run the native flow (diagnostics)');

    expect(
      find.text('09:05:07  requestReview → error review_flow_failed (boom)'),
      findsOneWidget,
    );
  });
}
