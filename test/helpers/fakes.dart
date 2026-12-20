import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A clock that only moves when a test says so.
class FakeClock implements ReviewClock {
  new(this.time);

  DateTime time;

  void advance(Duration duration) => time = time.add(duration);

  @override
  DateTime now() => time;
}

/// A store in memory, which can fail on demand.
class MemoryStore implements ReviewStateStore {
  new([this.saved]);

  ReviewState? saved;
  Object? loadError;
  Object? saveError;

  @override
  Future<ReviewState?> load() async {
    if (loadError case final error?) {
      Error.throwWithStackTrace(error, StackTrace.current);
    }
    return saved;
  }

  @override
  Future<void> save(ReviewState state) async {
    if (saveError case final error?) {
      Error.throwWithStackTrace(error, StackTrace.current);
    }
    saved = state;
  }

  @override
  Future<void> clear() async => saved = null;
}

/// Preferences in memory, with only the methods that the plugin uses.
class FakePreferences extends Fake implements SharedPreferencesAsync {
  final Map<String, String> values = {};

  @override
  Future<String?> getString(String key) async => values[key];

  @override
  Future<void> setString(String key, String value) async => values[key] = value;

  @override
  Future<void> remove(String key) async => values.remove(key);
}
