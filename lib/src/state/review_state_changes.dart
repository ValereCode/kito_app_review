import 'package:kito_app_review/src/state/review_state.dart';

/// The only ways a [ReviewState] can change. Not part of the public API.
extension ReviewStateChanges on ReviewState {
  /// Counts a launch of [version].
  ReviewState launched({required DateTime at, required String version}) =>
      _copyWith(
        launchCount: launchCount + 1,
        firstSeenAt: firstSeenAt ?? at,
        lastVersion: version,
      );

  /// Counts a significant event.
  ReviewState withEvent() =>
      _copyWith(significantEvents: significantEvents + 1);

  /// Counts a request sent by [version], and starts the events over.
  ReviewState requested({required DateTime at, required String version}) =>
      _copyWith(
        significantEvents: 0,
        lastRequestAt: at,
        totalRequests: totalRequests + 1,
        requestsByVersion: Map.unmodifiable({
          ...requestsByVersion,
          version: (requestsByVersion[version] ?? 0) + 1,
        }),
      );

  /// Forgets the request counted since [before], because it failed.
  ///
  /// Events logged in the meantime are kept.
  ReviewState withoutRequest(ReviewState before) => ReviewState(
    launchCount: launchCount,
    significantEvents: before.significantEvents + significantEvents,
    firstSeenAt: firstSeenAt,
    lastRequestAt: before.lastRequestAt,
    totalRequests: before.totalRequests,
    requestsByVersion: before.requestsByVersion,
    lastVersion: lastVersion,
    suppressedUntil: suppressedUntil,
  );

  /// Pauses requests until [until], unless a longer pause is already set.
  ReviewState suppressed({required DateTime until}) {
    final current = suppressedUntil;
    return current != null && current.isAfter(until)
        ? this
        : _copyWith(suppressedUntil: until);
  }

  ReviewState _copyWith({
    int? launchCount,
    int? significantEvents,
    DateTime? firstSeenAt,
    DateTime? lastRequestAt,
    int? totalRequests,
    Map<String, int>? requestsByVersion,
    String? lastVersion,
    DateTime? suppressedUntil,
  }) => ReviewState(
    launchCount: launchCount ?? this.launchCount,
    significantEvents: significantEvents ?? this.significantEvents,
    firstSeenAt: firstSeenAt ?? this.firstSeenAt,
    lastRequestAt: lastRequestAt ?? this.lastRequestAt,
    totalRequests: totalRequests ?? this.totalRequests,
    requestsByVersion: requestsByVersion ?? this.requestsByVersion,
    lastVersion: lastVersion ?? this.lastVersion,
    suppressedUntil: suppressedUntil ?? this.suppressedUntil,
  );
}
