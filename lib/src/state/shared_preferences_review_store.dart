import 'dart:convert';

import 'package:kito_app_review/src/state/review_state.dart';
import 'package:kito_app_review/src/state/review_state_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The default [ReviewStateStore], which uses `shared_preferences`.
class SharedPreferencesReviewStore implements ReviewStateStore {
  /// Creates the store, optionally with your own [preferences].
  const new({SharedPreferencesAsync? preferences}) : _custom = preferences;

  /// The key that holds the whole state, as JSON.
  static const key = 'kito_app_review.v1';

  final SharedPreferencesAsync? _custom;

  // Created late, so that a missing platform fails in a call, not in `init()`.
  SharedPreferencesAsync get _preferences =>
      _custom ?? SharedPreferencesAsync();

  @override
  Future<ReviewState?> load() async {
    final text = await _preferences.getString(key);
    if (text == null) return null;
    final json = jsonDecode(text);
    if (json is! Map<String, Object?>) {
      throw FormatException('ReviewState: not a JSON object', text);
    }
    return ReviewState.fromJson(json);
  }

  @override
  Future<void> save(ReviewState state) async {
    await _preferences.setString(key, jsonEncode(state));
  }

  @override
  Future<void> clear() async {
    await _preferences.remove(key);
  }
}
