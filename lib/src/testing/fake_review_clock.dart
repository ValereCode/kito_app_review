import 'package:kito_app_review/src/clock.dart';

/// A [ReviewClock] for tests, which only moves when told to.
class FakeReviewClock implements ReviewClock {
  /// Creates a clock that stays at [time].
  new(this.time);

  /// The time that [now] returns.
  DateTime time;

  /// Moves the clock forward by [duration].
  void advance(Duration duration) => time = time.add(duration);

  @override
  DateTime now() => time;
}
