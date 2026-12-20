import 'package:flutter/services.dart';
import 'package:kito_app_review/src/engine/review_engine.dart';
import 'package:kito_app_review/src/models/app_info.dart';
import 'package:kito_app_review/src/models/review_engine_exception.dart';

/// The [ReviewEngine] that talks to the platform code of this plugin.
class MethodChannelReviewEngine implements ReviewEngine {
  /// Creates the engine.
  const new();

  static const _channel = MethodChannel('kito_app_review');

  @override
  Future<bool> isAvailable() async =>
      await _invoke<bool>('isAvailable') ?? false;

  @override
  Future<AppInfo> getAppInfo() async {
    final map = await _invoke<Map<Object?, Object?>>('getAppInfo');
    try {
      return AppInfo.fromMap(map ?? const {});
    } on FormatException catch (e) {
      throw ReviewEngineException(
        ReviewEngineErrorCode.appInfoFailed,
        e.message,
      );
    }
  }

  @override
  Future<void> requestReview() => _invoke<void>('requestReview');

  @override
  Future<bool> openStoreListing() async =>
      await _invoke<bool>('openStoreListing') ?? false;

  Future<T?> _invoke<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } on PlatformException catch (e) {
      final code = ReviewEngineErrorCode.fromCode(e.code);
      throw ReviewEngineException(
        code,
        // Keep the original code when there is no value for it.
        code == ReviewEngineErrorCode.unknown
            ? '${e.code}: ${e.message}'
            : e.message,
      );
    } on MissingPluginException catch (e) {
      throw ReviewEngineException(ReviewEngineErrorCode.unknown, e.message);
    }
  }
}
