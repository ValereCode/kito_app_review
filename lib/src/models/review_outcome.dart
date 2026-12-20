import 'package:flutter/foundation.dart';

/// The result of asking for a review.
///
/// The store never tells whether the card was shown or whether the user left a
/// review, so no outcome claims it.
@immutable
sealed class ReviewOutcome {
  const new();
}

/// The request was sent to the store.
///
/// This does not mean that the card was shown.
final class ReviewRequested extends ReviewOutcome {
  /// Creates this outcome.
  const new();

  @override
  String toString() => 'ReviewRequested()';
}

/// The rules do not allow a request now.
final class ReviewNotEligible extends ReviewOutcome {
  /// Creates this outcome with every reason that applies.
  const new(this.reasons);

  /// Every rule that refused the request.
  final List<IneligibilityReason> reasons;

  @override
  String toString() => 'ReviewNotEligible($reasons)';
}

/// The rules allow a request, but this device or this install does not.
final class ReviewUnavailable extends ReviewOutcome {
  /// Creates this outcome.
  const new(this.reason);

  /// What prevents the request.
  final ReviewUnavailableReason reason;

  @override
  String toString() => 'ReviewUnavailable($reason)';
}

/// The request failed.
///
/// The app should carry on as usual and not tell the user.
final class ReviewFailed extends ReviewOutcome {
  /// Creates this outcome.
  const new(this.error);

  /// The original error, for debugging.
  final Object error;

  @override
  String toString() => 'ReviewFailed($error)';
}

/// What prevents a review request on this device or this install.
enum ReviewUnavailableReason {
  /// The store is not present on the device.
  noStore,

  /// The app was not installed from the store.
  notInstalledFromStore,

  /// The app has no visible screen to attach the review flow to.
  noActivity,
}

/// A rule that refuses a review request.
enum IneligibilityReason {
  /// The plugin has not been initialized.
  notInitialized,

  /// The app has not been launched enough times.
  tooFewLaunches,

  /// The app was installed too recently.
  tooFewDaysSinceInstall,

  /// Not enough significant events since the last request.
  tooFewSignificantEvents,

  /// The last request is too recent.
  cooldownActive,

  /// This version of the app has used all its requests.
  versionCapReached,

  /// The app has used all its requests.
  totalCapReached,

  /// A request was already sent in this session.
  alreadyRequestedThisSession,

  /// The app has paused requests for a while.
  suppressed,
}
