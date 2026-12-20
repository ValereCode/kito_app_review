import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

void main() {
  test('is eligible only without any reason', () {
    final reasons = [...IneligibilityReason.values];

    expect(Eligibility(reasons).isEligible, isFalse);
    expect(const Eligibility([]).isEligible, isTrue);
  });

  test('a forced result is eligible and keeps its reasons', () {
    const forced = Eligibility([
      IneligibilityReason.suppressed,
    ], isForced: true);

    expect(forced.isEligible, isTrue);
    expect(
      forced.toString(),
      'Eligibility(isEligible: true, '
      'reasons: [IneligibilityReason.suppressed], isForced: true)',
    );
  });
}
