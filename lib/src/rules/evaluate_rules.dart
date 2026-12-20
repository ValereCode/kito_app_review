import 'package:kito_app_review/src/models/review_outcome.dart';
import 'package:kito_app_review/src/rules/review_rules.dart';
import 'package:kito_app_review/src/state/review_state.dart';

/// Checks every rule, and returns the reasons of those that refuse a request.
///
/// It does not stop at the first refusal, so that debugging shows them all.
List<IneligibilityReason> evaluateRules({
  required ReviewRules rules,
  required ReviewState state,
  required DateTime now,
  required DateTime installedAt,
  required String version,
  required bool requestedThisSession,
}) {
  final suppressedUntil = state.suppressedUntil;
  final lastRequestAt = state.lastRequestAt;
  final requestsForVersion = state.requestsByVersion[version] ?? 0;

  return List.unmodifiable([
    if (suppressedUntil != null && now.isBefore(suppressedUntil))
      IneligibilityReason.suppressed,
    if (requestedThisSession) IneligibilityReason.alreadyRequestedThisSession,
    if (state.launchCount < rules.minLaunches)
      IneligibilityReason.tooFewLaunches,
    if (now.difference(installedAt) < Duration(days: rules.minDaysSinceInstall))
      IneligibilityReason.tooFewDaysSinceInstall,
    if (state.significantEvents < rules.minSignificantEvents)
      IneligibilityReason.tooFewSignificantEvents,
    if (lastRequestAt != null && now.difference(lastRequestAt) < rules.cooldown)
      IneligibilityReason.cooldownActive,
    if (requestsForVersion >= rules.maxRequestsPerVersion)
      IneligibilityReason.versionCapReached,
    if (state.totalRequests >= rules.maxRequestsTotal)
      IneligibilityReason.totalCapReached,
  ]);
}
