import 'package:kito_app_review/src/engine/review_engine.dart';

/// Why a [ReviewEngine] call failed.
enum ReviewEngineErrorCode {
  /// No activity is attached, so the review flow has nowhere to appear.
  noActivity('no_activity'),

  /// Another review flow has not finished yet.
  alreadyInProgress('already_in_progress'),

  /// The store could not prepare or run the review flow.
  reviewFlowFailed('review_flow_failed'),

  /// The information about the app could not be read.
  appInfoFailed('app_info_failed'),

  /// Any other failure.
  unknown('unknown');

  new(this.code);

  /// Finds the value for a [code] sent by the platform, or [unknown].
  factory fromCode(String code) =>
      values.firstWhere((v) => v.code == code, orElse: () => unknown);

  /// The code used on the platform channel.
  final String code;
}

/// A failed call to a [ReviewEngine].
class ReviewEngineException implements Exception {
  /// Creates an exception with its [code] and the original [message].
  const new(this.code, [this.message]);

  /// Why the call failed.
  final ReviewEngineErrorCode code;

  /// The message of the original error, for debugging.
  final String? message;

  @override
  String toString() => 'ReviewEngineException(${code.code}): $message';
}
