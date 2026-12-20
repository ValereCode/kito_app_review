import 'package:flutter/foundation.dart';
import 'package:kito_app_review/src/models/review_outcome.dart';

/// Whether a review request is allowed now, and what refuses it.
@immutable
class Eligibility {
  /// Creates a result with every reason that refuses the request.
  const new(this.reasons, {this.isForced = false});

  /// Every rule that refuses the request. Empty when all of them agree.
  final List<IneligibilityReason> reasons;

  /// Whether the debug mode ignores [reasons].
  final bool isForced;

  /// Whether a request is allowed now.
  bool get isEligible => isForced || reasons.isEmpty;

  @override
  String toString() =>
      'Eligibility(isEligible: $isEligible, reasons: $reasons, '
      'isForced: $isForced)';
}
