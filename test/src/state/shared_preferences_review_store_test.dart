import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

import '../../helpers/fakes.dart';

void main() {
  late FakePreferences preferences;
  late SharedPreferencesReviewStore store;

  setUp(() {
    preferences = FakePreferences();
    store = SharedPreferencesReviewStore(preferences: preferences);
  });

  test('saves, loads and clears the state under a single key', () async {
    expect(await store.load(), isNull);

    const state = ReviewState(launchCount: 3, lastVersion: '1.0.0');
    await store.save(state);
    expect(preferences.values.keys, ['kito_app_review.v1']);
    expect(await store.load(), state);

    await store.clear();
    expect(preferences.values, isEmpty);
    expect(await store.load(), isNull);
  });

  test('throws when the saved text is corrupt', () async {
    for (final text in ['', '{', '[]', 'null', '{"launchCount": 1}']) {
      preferences.values[SharedPreferencesReviewStore.key] = text;
      await expectLater(store.load, throwsFormatException, reason: text);
    }
  });

  test('without a platform, fails in the call and not before', () async {
    const store = SharedPreferencesReviewStore();

    await expectLater(store.load, throwsStateError);
  });
}
