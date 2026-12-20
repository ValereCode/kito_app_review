import 'package:kito_app_review/src/engine/review_engine.dart';
import 'package:kito_app_review/src/models/app_info.dart';

/// The methods of [ReviewEngine], as recorded by [FakeReviewEngine].
enum ReviewEngineCall {
  /// [ReviewEngine.isAvailable].
  isAvailable,

  /// [ReviewEngine.getAppInfo].
  getAppInfo,

  /// [ReviewEngine.requestReview].
  requestReview,

  /// [ReviewEngine.openStoreListing].
  openStoreListing,
}

/// A [ReviewEngine] for tests, which never touches the platform.
class FakeReviewEngine implements ReviewEngine {
  /// Creates a fake whose calls all succeed by default.
  new({
    this.available = true,
    AppInfo? appInfo,
    this.storeListingOpens = true,
    this.delay = Duration.zero,
    Map<ReviewEngineCall, Object>? errors,
  }) : appInfo =
           appInfo ??
           AppInfo(
             versionName: '1.0.0',
             versionCode: 1,
             firstInstallTime: DateTime.utc(2026),
             installerPackage: 'com.android.vending',
           ),
       errors = {...?errors};

  /// The answer of [isAvailable].
  bool available;

  /// The answer of [getAppInfo].
  AppInfo appInfo;

  /// The answer of [openStoreListing].
  bool storeListingOpens;

  /// How long each call takes.
  Duration delay;

  /// What each call throws. A call without an entry succeeds.
  final Map<ReviewEngineCall, Object> errors;

  /// The calls received so far, in order.
  final List<ReviewEngineCall> calls = [];

  @override
  Future<bool> isAvailable() =>
      _answer(ReviewEngineCall.isAvailable, () => available);

  @override
  Future<AppInfo> getAppInfo() =>
      _answer(ReviewEngineCall.getAppInfo, () => appInfo);

  @override
  Future<void> requestReview() =>
      _answer(ReviewEngineCall.requestReview, () {});

  @override
  Future<bool> openStoreListing() =>
      _answer(ReviewEngineCall.openStoreListing, () => storeListingOpens);

  Future<T> _answer<T>(ReviewEngineCall call, T Function() value) async {
    calls.add(call);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    final error = errors[call];
    if (error != null) Error.throwWithStackTrace(error, StackTrace.current);
    return value();
  }
}
