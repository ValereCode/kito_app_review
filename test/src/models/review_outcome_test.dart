import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

void main() {
  test('every outcome describes itself', () {
    const outcomes = <ReviewOutcome, String>{
      ReviewRequested(): 'ReviewRequested()',
      ReviewNotEligible([IneligibilityReason.cooldownActive]):
          'ReviewNotEligible([IneligibilityReason.cooldownActive])',
      ReviewUnavailable(ReviewUnavailableReason.noStore):
          'ReviewUnavailable(ReviewUnavailableReason.noStore)',
      ReviewFailed('boom'): 'ReviewFailed(boom)',
    };

    for (final MapEntry(key: outcome, value: text) in outcomes.entries) {
      expect(outcome.toString(), text);
    }
  });
}
