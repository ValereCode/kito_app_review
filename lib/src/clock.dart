/// Gives the current time to the rules.
///
/// Implement it to control the time, for example in tests.
class ReviewClock {
  /// Creates a clock that follows the device.
  const new();

  /// The current time.
  DateTime now() => DateTime.now();
}
