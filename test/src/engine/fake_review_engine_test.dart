import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review/testing.dart';

void main() {
  test('succeeds by default and records the calls in order', () async {
    final engine = FakeReviewEngine();

    expect(await engine.isAvailable(), isTrue);
    expect(await engine.getAppInfo(), engine.appInfo);
    await engine.requestReview();
    expect(await engine.openStoreListing(), isTrue);

    expect(engine.calls, ReviewEngineCall.values);
  });

  test('returns the configured answers', () async {
    final appInfo = AppInfo(
      versionName: '9.9.9',
      versionCode: 9,
      firstInstallTime: DateTime.utc(2020),
      installerPackage: null,
    );
    final engine = FakeReviewEngine(
      available: false,
      appInfo: appInfo,
      storeListingOpens: false,
    );

    expect(await engine.isAvailable(), isFalse);
    expect(await engine.getAppInfo(), appInfo);
    expect(await engine.openStoreListing(), isFalse);
  });

  test('throws the configured error, only for its call', () async {
    const error = ReviewEngineException(ReviewEngineErrorCode.noActivity);
    final engine = FakeReviewEngine(
      errors: {ReviewEngineCall.requestReview: error},
    );

    await expectLater(engine.requestReview(), throwsA(same(error)));
    expect(await engine.isAvailable(), isTrue);

    engine.errors.clear();
    await engine.requestReview();
    expect(
      engine.calls.where((c) => c == ReviewEngineCall.requestReview),
      hasLength(2),
    );
  });

  testWidgets('waits for the configured delay', (tester) async {
    final engine = FakeReviewEngine(delay: const Duration(seconds: 2));
    var done = false;
    final call = engine.requestReview().then((_) => done = true);

    await tester.pump(const Duration(seconds: 1));
    expect(done, isFalse);

    await tester.pump(const Duration(seconds: 1));
    await call;
    expect(done, isTrue);
  });
}
