import 'package:flutter/foundation.dart';
import 'package:kito_app_review/src/models/review_outcome.dart';

/// Something the plugin did, for analytics and debugging.
@immutable
sealed class ReviewEvent {
  const new();
}

/// A launch of the app was counted.
final class ReviewLaunchCounted extends ReviewEvent {
  /// Creates this event.
  const new(this.launchCount);

  /// How many launches were counted so far.
  final int launchCount;

  @override
  String toString() => 'ReviewLaunchCounted($launchCount)';
}

/// A significant event was logged by the app.
final class ReviewSignificantEventLogged extends ReviewEvent {
  /// Creates this event.
  const new(this.name, this.count);

  /// The name given by the app, if any.
  final String? name;

  /// How many significant events were logged since the last request.
  final int count;

  @override
  String toString() => 'ReviewSignificantEventLogged($name, $count)';
}

/// A request was sent to the store.
///
/// This does not mean that the card was shown.
final class ReviewRequestSent extends ReviewEvent {
  /// Creates this event.
  const new(this.version);

  /// The version of the app that sent the request.
  final String version;

  @override
  String toString() => 'ReviewRequestSent($version)';
}

/// The rules refused a request.
final class ReviewRequestRefused extends ReviewEvent {
  /// Creates this event.
  const new(this.reasons);

  /// Every rule that refused the request.
  final List<IneligibilityReason> reasons;

  @override
  String toString() => 'ReviewRequestRefused($reasons)';
}

/// The rules allowed a request, but this device or this install does not.
final class ReviewRequestUnavailable extends ReviewEvent {
  /// Creates this event.
  const new(this.reason);

  /// What prevented the request.
  final ReviewUnavailableReason reason;

  @override
  String toString() => 'ReviewRequestUnavailable($reason)';
}

/// Something failed. The plugin carries on, and so should the app.
final class ReviewErrorOccurred extends ReviewEvent {
  /// Creates this event.
  const new(this.error, this.stackTrace);

  /// The original error.
  final Object error;

  /// Where [error] comes from.
  final StackTrace stackTrace;

  @override
  String toString() => 'ReviewErrorOccurred($error)';
}
