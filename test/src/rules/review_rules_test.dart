import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

void main() {
  test('the defaults are those of the spec', () {
    const rules = ReviewRules();

    expect(rules.minLaunches, 5);
    expect(rules.minDaysSinceInstall, 3);
    expect(rules.minSignificantEvents, 3);
    expect(rules.cooldown, const Duration(days: 30));
    expect(rules.maxRequestsPerVersion, 1);
    expect(rules.maxRequestsTotal, 4);
  });

  test('negative values are refused in debug', () {
    final negative = int.parse('-1');

    final creations = [
      () => ReviewRules(minLaunches: negative),
      () => ReviewRules(minDaysSinceInstall: negative),
      () => ReviewRules(minSignificantEvents: negative),
      () => ReviewRules(maxRequestsPerVersion: negative),
      () => ReviewRules(maxRequestsTotal: negative),
    ];
    for (final create in creations) {
      expect(create, throwsAssertionError);
    }
  });
}
