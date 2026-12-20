import 'package:flutter/foundation.dart';

/// When a review request is allowed.
///
/// Every condition must hold. The defaults are careful on purpose: the store
/// limits how often it shows the card, so asking more often does not help.
@immutable
class ReviewRules {
  /// Creates rules, with careful defaults.
  const new({
    this.minLaunches = 5,
    this.minDaysSinceInstall = 3,
    this.minSignificantEvents = 3,
    this.cooldown = const Duration(days: 30),
    this.maxRequestsPerVersion = 1,
    this.maxRequestsTotal = 4,
  }) : assert(minLaunches >= 0, 'minLaunches cannot be negative'),
       assert(minDaysSinceInstall >= 0, 'minDaysSinceInstall is negative'),
       assert(minSignificantEvents >= 0, 'minSignificantEvents is negative'),
       assert(maxRequestsPerVersion >= 0, 'maxRequestsPerVersion is negative'),
       assert(maxRequestsTotal >= 0, 'maxRequestsTotal is negative');

  /// How many times the app must have been launched.
  final int minLaunches;

  /// How many full days must have passed since the app was installed.
  final int minDaysSinceInstall;

  /// How many significant events are needed since the last request.
  final int minSignificantEvents;

  /// How long to wait after a request before the next one.
  final Duration cooldown;

  /// How many requests a single version of the app can send.
  final int maxRequestsPerVersion;

  /// How many requests the app can ever send on this install.
  final int maxRequestsTotal;
}
