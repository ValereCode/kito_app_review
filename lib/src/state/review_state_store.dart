import 'package:kito_app_review/src/state/review_state.dart';

/// Where the plugin keeps its [ReviewState] between launches.
///
/// Implement it to use the storage of your app. A method may throw: the plugin
/// reports the error in its events and carries on.
abstract interface class ReviewStateStore {
  /// Reads the saved state, or `null` when nothing was saved yet.
  ///
  /// Throws when the saved state cannot be read. The plugin then starts over
  /// from an empty state.
  Future<ReviewState?> load();

  /// Saves [state], replacing the previous one.
  Future<void> save(ReviewState state);

  /// Deletes the saved state.
  Future<void> clear();
}
