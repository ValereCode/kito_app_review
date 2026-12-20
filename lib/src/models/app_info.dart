import 'package:flutter/foundation.dart';

/// Information about the running app, read from the platform.
@immutable
class AppInfo {
  /// Creates an app description.
  const new({
    required this.versionName,
    required this.versionCode,
    required this.firstInstallTime,
    required this.installerPackage,
  });

  /// Reads the answer of the `getAppInfo` channel method.
  ///
  /// Throws a [FormatException] when a key is missing or has the wrong type.
  factory fromMap(Map<Object?, Object?> map) {
    return AppInfo(
      versionName: _read<String>(map, 'versionName'),
      versionCode: _read<int>(map, 'versionCode'),
      firstInstallTime: DateTime.fromMillisecondsSinceEpoch(
        _read<int>(map, 'firstInstallTime'),
        isUtc: true,
      ),
      installerPackage: _read<String?>(map, 'installerPackage'),
    );
  }

  static T _read<T>(Map<Object?, Object?> map, String key) {
    if (!map.containsKey(key)) {
      throw FormatException('AppInfo: missing key "$key"');
    }
    final value = map[key];
    if (value is! T) {
      throw FormatException(
        'AppInfo: "$key" should be a $T, got ${value.runtimeType}',
      );
    }
    return value;
  }

  /// The version shown to users, such as `1.2.3`. Empty if the app has none.
  final String versionName;

  /// The internal version number, which grows with each release.
  final int versionCode;

  /// When the app was first installed on this device, in UTC.
  final DateTime firstInstallTime;

  /// The identifier of the app that installed this one, if known.
  ///
  /// It is `com.android.vending` for an app installed from Google Play.
  final String? installerPackage;

  @override
  bool operator ==(Object other) =>
      other is AppInfo &&
      other.versionName == versionName &&
      other.versionCode == versionCode &&
      other.firstInstallTime == firstInstallTime &&
      other.installerPackage == installerPackage;

  @override
  int get hashCode =>
      Object.hash(versionName, versionCode, firstInstallTime, installerPackage);

  @override
  String toString() =>
      'AppInfo(versionName: $versionName, versionCode: $versionCode, '
      'firstInstallTime: $firstInstallTime, '
      'installerPackage: $installerPackage)';
}
