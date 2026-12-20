import 'package:kito_app_review/src/models/app_info.dart';
import 'package:kito_app_review/src/models/review_engine_exception.dart';

/// Access to the store features of the platform.
///
/// Implement it to replace the platform, for example in tests. A failed call
/// throws a [ReviewEngineException].
abstract interface class ReviewEngine {
  /// Whether the store is present and is where the app was installed from.
  Future<bool> isAvailable();

  /// Reads the version and the install details of the app.
  Future<AppInfo> getAppInfo();

  /// Asks the store to run its review flow, and completes when the flow ends.
  ///
  /// Completing does not mean that the card was shown or that the user left a
  /// review: the store does not tell. Never call it from a button, because the
  /// store may show nothing; use [openStoreListing] there.
  Future<void> requestReview();

  /// Opens the page of the app in the store.
  ///
  /// Returns whether something could be opened.
  Future<bool> openStoreListing();
}
