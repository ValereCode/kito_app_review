import 'package:flutter/foundation.dart';

/// Options that help during development.
@immutable
class ReviewDebug {
  /// Creates options, all off by default.
  const new({this.forceEligible = false, this.logToConsole = false});

  /// Whether to ignore the rules.
  ///
  /// The store still applies its own limits, so the card may not appear. This
  /// option does nothing in release builds.
  final bool forceEligible;

  /// Whether to write every event to the console.
  final bool logToConsole;
}
