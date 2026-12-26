/// Test helpers for apps that use `kito_app_review`.
///
/// ```dart
/// final review = KitoAppReview.forTesting();
/// await review.init(
///   store: MemoryReviewStateStore(),
///   engine: FakeReviewEngine(),
///   clock: FakeReviewClock(DateTime.utc(2026)),
/// );
/// ```
library;

export 'src/engine/fake_review_engine.dart';
export 'src/testing/fake_review_clock.dart';
export 'src/testing/memory_review_state_store.dart';
