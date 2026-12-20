import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review/kito_app_review.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('kito_app_review');
  const engine = MethodChannelReviewEngine();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final received = <MethodCall>[];

  void answerWith(Object? Function() answer) {
    messenger.setMockMethodCallHandler(channel, (call) async {
      received.add(call);
      return answer();
    });
  }

  setUp(received.clear);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  final methods = <String, Future<Object?> Function()>{
    'isAvailable': engine.isAvailable,
    'getAppInfo': engine.getAppInfo,
    'requestReview': () async {
      await engine.requestReview();
      return null;
    },
    'openStoreListing': engine.openStoreListing,
  };

  final appInfoMap = {
    'versionName': '1.2.3',
    'versionCode': 42,
    'firstInstallTime': 0,
    'installerPackage': null,
  };

  group('successful calls', () {
    final answers = <String, List<(Object?, Object?)>>{
      'isAvailable': [(true, true), (false, false), (null, false)],
      'getAppInfo': [(appInfoMap, AppInfo.fromMap(appInfoMap))],
      'requestReview': [(null, null)],
      'openStoreListing': [(true, true), (false, false), (null, false)],
    };

    for (final MapEntry(key: method, value: cases) in answers.entries) {
      for (final (answer, expected) in cases) {
        test('$method converts $answer', () async {
          answerWith(() => answer);

          expect(await methods[method]!(), expected);

          expect(received.single.method, method);
          expect(received.single.arguments, isNull);
        });
      }
    }
  });

  group('platform errors', () {
    const codes = {
      'no_activity': ReviewEngineErrorCode.noActivity,
      'already_in_progress': ReviewEngineErrorCode.alreadyInProgress,
      'review_flow_failed': ReviewEngineErrorCode.reviewFlowFailed,
      'app_info_failed': ReviewEngineErrorCode.appInfoFailed,
    };

    test('the table covers every code', () {
      expect({
        ...codes.values,
        ReviewEngineErrorCode.unknown,
      }, ReviewEngineErrorCode.values.toSet());
    });

    for (final MapEntry(key: code, value: expected) in codes.entries) {
      test('$code becomes $expected', () {
        answerWith(() => throw PlatformException(code: code, message: 'why'));

        expect(
          engine.requestReview(),
          throwsA(_engineException(expected, 'why')),
        );
      });
    }

    for (final MapEntry(key: method, value: call) in methods.entries) {
      test('$method turns an unknown code into unknown', () {
        answerWith(() => throw PlatformException(code: 'odd', message: 'why'));

        expect(
          call(),
          throwsA(_engineException(ReviewEngineErrorCode.unknown, 'odd: why')),
        );
      });

      test('$method reports a missing platform side as unknown', () {
        expect(
          call(),
          throwsA(
            _engineException(ReviewEngineErrorCode.unknown, contains(method)),
          ),
        );
      });
    }
  });

  group('getAppInfo with an invalid answer', () {
    for (final answer in [null, <String, Object?>{}]) {
      test('$answer becomes appInfoFailed', () {
        answerWith(() => answer);

        expect(
          engine.getAppInfo(),
          throwsA(
            _engineException(
              ReviewEngineErrorCode.appInfoFailed,
              contains('versionName'),
            ),
          ),
        );
      });
    }
  });

  test('the exception shows its code and message', () {
    expect(
      const ReviewEngineException(
        ReviewEngineErrorCode.noActivity,
        'why',
      ).toString(),
      'ReviewEngineException(no_activity): why',
    );
  });
}

Matcher _engineException(ReviewEngineErrorCode code, Object? message) =>
    isA<ReviewEngineException>()
        .having((e) => e.code, 'code', code)
        .having((e) => e.message, 'message', message);
