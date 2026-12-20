import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

void main() {
  test('every event describes itself', () {
    final events = <ReviewEvent, String>{
      const ReviewLaunchCounted(2): 'ReviewLaunchCounted(2)',
      const ReviewSignificantEventLogged('export', 3):
          'ReviewSignificantEventLogged(export, 3)',
      const ReviewRequestSent('1.0.0'): 'ReviewRequestSent(1.0.0)',
      const ReviewRequestRefused([IneligibilityReason.suppressed]):
          'ReviewRequestRefused([IneligibilityReason.suppressed])',
      const ReviewRequestUnavailable(ReviewUnavailableReason.noStore):
          'ReviewRequestUnavailable(ReviewUnavailableReason.noStore)',
      ReviewErrorOccurred('boom', StackTrace.current):
          'ReviewErrorOccurred(boom)',
    };

    for (final MapEntry(key: event, value: text) in events.entries) {
      expect(event.toString(), text);
    }
  });
}
