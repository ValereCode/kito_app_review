import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

void main() {
  Map<Object?, Object?> validMap() => {
    'versionName': '1.2.3',
    'versionCode': 42,
    'firstInstallTime': 1700000000000,
    'installerPackage': 'com.android.vending',
  };

  final expected = AppInfo(
    versionName: '1.2.3',
    versionCode: 42,
    firstInstallTime: DateTime.utc(2023, 11, 14, 22, 13, 20),
    installerPackage: 'com.android.vending',
  );

  group('fromMap', () {
    test('reads every value', () {
      expect(AppInfo.fromMap(validMap()), expected);
    });

    test('accepts a null installer', () {
      final info = AppInfo.fromMap(validMap()..['installerPackage'] = null);

      expect(info.installerPackage, isNull);
    });

    for (final key in validMap().keys.cast<String>()) {
      test('throws when "$key" is missing', () {
        expect(
          () => AppInfo.fromMap(validMap()..remove(key)),
          throwsA(_formatExceptionAbout(key)),
        );
      });

      test('throws when "$key" has the wrong type', () {
        expect(
          () => AppInfo.fromMap(validMap()..[key] = 1.5),
          throwsA(_formatExceptionAbout(key)),
        );
      });

      if (key != 'installerPackage') {
        test('throws when "$key" is null', () {
          expect(
            () => AppInfo.fromMap(validMap()..[key] = null),
            throwsA(_formatExceptionAbout(key)),
          );
        });
      }
    }
  });

  test('equality covers every field', () {
    final same = AppInfo.fromMap(validMap());
    expect(same.hashCode, expected.hashCode);

    final changes = {
      'versionName': 'other',
      'versionCode': 43,
      'firstInstallTime': 0,
      'installerPackage': null,
    };
    for (final MapEntry(:key, :value) in changes.entries) {
      expect(
        AppInfo.fromMap(validMap()..[key] = value),
        isNot(expected),
        reason: key,
      );
    }
  });

  test('toString shows every value', () {
    expect(
      expected.toString(),
      allOf(
        contains('1.2.3'),
        contains('42'),
        contains('2023-11-14'),
        contains('com.android.vending'),
      ),
    );
  });
}

Matcher _formatExceptionAbout(String key) =>
    isA<FormatException>().having((e) => e.message, 'message', contains(key));
