import 'package:flutter/foundation.dart';

/// What the plugin remembers between launches.
@immutable
class ReviewState {
  /// Creates a state. Without arguments, it is the state of a new install.
  const new({
    this.launchCount = 0,
    this.significantEvents = 0,
    this.firstSeenAt,
    this.lastRequestAt,
    this.totalRequests = 0,
    this.requestsByVersion = const {},
    this.lastVersion,
    this.suppressedUntil,
  });

  /// Reads the result of [toJson].
  ///
  /// Throws a [FormatException] when a value is missing or wrong.
  factory fromJson(Map<String, Object?> json) {
    final requestsByVersion = json['requestsByVersion'];
    if (requestsByVersion is! Map<String, Object?>) {
      throw const FormatException('ReviewState: wrong "requestsByVersion"');
    }
    final lastVersion = json['lastVersion'];
    if (lastVersion is! String?) {
      throw const FormatException('ReviewState: wrong "lastVersion"');
    }
    return ReviewState(
      launchCount: _count(json, 'launchCount'),
      significantEvents: _count(json, 'significantEvents'),
      firstSeenAt: _date(json, 'firstSeenAt'),
      lastRequestAt: _date(json, 'lastRequestAt'),
      totalRequests: _count(json, 'totalRequests'),
      requestsByVersion: Map.unmodifiable({
        for (final version in requestsByVersion.keys)
          version: _count(requestsByVersion, version),
      }),
      lastVersion: lastVersion,
      suppressedUntil: _date(json, 'suppressedUntil'),
    );
  }

  static int _count(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is int && value >= 0) return value;
    throw FormatException('ReviewState: wrong "$key"', value);
  }

  static DateTime? _date(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return DateTime.parse(value).toUtc();
    throw FormatException('ReviewState: wrong "$key"', value);
  }

  /// How many times the app was launched.
  final int launchCount;

  /// How many significant events were logged since the last request.
  final int significantEvents;

  /// When the plugin first ran, in UTC.
  ///
  /// It replaces the install date when the platform does not give it.
  final DateTime? firstSeenAt;

  /// When the last request was sent, in UTC.
  final DateTime? lastRequestAt;

  /// How many requests were ever sent.
  final int totalRequests;

  /// How many requests each version of the app sent.
  final Map<String, int> requestsByVersion;

  /// The version of the app at the last launch.
  final String? lastVersion;

  /// Until when requests are paused, in UTC.
  final DateTime? suppressedUntil;

  /// Converts the state to JSON values, for storage.
  Map<String, Object?> toJson() => {
    'launchCount': launchCount,
    'significantEvents': significantEvents,
    'firstSeenAt': firstSeenAt?.toUtc().toIso8601String(),
    'lastRequestAt': lastRequestAt?.toUtc().toIso8601String(),
    'totalRequests': totalRequests,
    'requestsByVersion': requestsByVersion,
    'lastVersion': lastVersion,
    'suppressedUntil': suppressedUntil?.toUtc().toIso8601String(),
  };

  @override
  bool operator ==(Object other) =>
      other is ReviewState &&
      other.launchCount == launchCount &&
      other.significantEvents == significantEvents &&
      other.firstSeenAt == firstSeenAt &&
      other.lastRequestAt == lastRequestAt &&
      other.totalRequests == totalRequests &&
      mapEquals(other.requestsByVersion, requestsByVersion) &&
      other.lastVersion == lastVersion &&
      other.suppressedUntil == suppressedUntil;

  @override
  int get hashCode => Object.hash(
    launchCount,
    significantEvents,
    firstSeenAt,
    lastRequestAt,
    totalRequests,
    Object.hashAllUnordered(
      requestsByVersion.entries.map((e) => Object.hash(e.key, e.value)),
    ),
    lastVersion,
    suppressedUntil,
  );

  @override
  String toString() => 'ReviewState(${toJson()})';
}
