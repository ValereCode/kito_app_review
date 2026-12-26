import 'package:kito_app_review/src/state/review_state.dart';
import 'package:kito_app_review/src/state/review_state_store.dart';

/// A [ReviewStateStore] for tests, which keeps the state in memory.
class MemoryReviewStateStore implements ReviewStateStore {
  /// Creates a store, empty or with a [saved] state.
  new([this.saved]);

  /// The saved state, or `null` when nothing is saved.
  ReviewState? saved;

  /// What [load] throws, if set.
  Object? loadError;

  /// What [save] throws, if set.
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
