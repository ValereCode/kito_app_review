/// Shows the Google Play review card at the right moment, with configurable
/// rules and strict store policy compliance.
///
/// Three calls are enough. The plugin decides alone whether it is time to ask:
///
/// ```dart
/// // At startup.
/// await KitoAppReview.instance.init();
///
/// // After something went well for the user.
/// KitoAppReview.instance.logEvent('export_success');
///
/// // At a quiet point of the user journey, never from a button.
/// await KitoAppReview.instance.requestIfEligible();
/// ```
///
/// A "Rate the app" button calls `KitoAppReview.instance.openStoreListing()`
/// instead.
/// The store never tells whether the card was shown or whether the user left a
/// review, so no result claims it.
library;

export 'src/clock.dart';
export 'src/engine/method_channel_review_engine.dart';
export 'src/engine/review_engine.dart';
export 'src/kito_app_review.dart';
export 'src/models/app_info.dart';
export 'src/models/review_debug.dart';
export 'src/models/review_engine_exception.dart';
export 'src/models/review_event.dart';
export 'src/models/review_outcome.dart';
export 'src/rules/eligibility.dart';
export 'src/rules/review_rules.dart';
export 'src/state/review_state.dart';
export 'src/state/review_state_store.dart';
export 'src/state/shared_preferences_review_store.dart';
