import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:kito_app_review/src/clock.dart';
import 'package:kito_app_review/src/debug_tap_guard.dart';
import 'package:kito_app_review/src/engine/method_channel_review_engine.dart';
import 'package:kito_app_review/src/engine/review_engine.dart';
import 'package:kito_app_review/src/models/app_info.dart';
import 'package:kito_app_review/src/models/review_debug.dart';
import 'package:kito_app_review/src/models/review_engine_exception.dart';
import 'package:kito_app_review/src/models/review_event.dart';
import 'package:kito_app_review/src/models/review_outcome.dart';
import 'package:kito_app_review/src/rules/eligibility.dart';
import 'package:kito_app_review/src/rules/evaluate_rules.dart';
import 'package:kito_app_review/src/rules/review_rules.dart';
import 'package:kito_app_review/src/state/review_state.dart';
import 'package:kito_app_review/src/state/review_state_changes.dart';
import 'package:kito_app_review/src/state/review_state_store.dart';
import 'package:kito_app_review/src/state/shared_preferences_review_store.dart';

/// Asks for a store review at the right moment, within the store policy.
///
/// Call [init] at startup, [logEvent] after something went well for the user,
/// and [requestIfEligible] at a quiet point of the user journey. The plugin
/// decides whether it is time to ask.
///
/// No method throws: errors are reported in [events].
class KitoAppReview {
  new _() : _isRelease = kReleaseMode;

  /// Creates a separate instance, to test an app or this plugin.
  @visibleForTesting
  new forTesting({this._isRelease = kReleaseMode});

  /// The instance to use in an app.
  static final instance = KitoAppReview._();

  // The installer of an app that comes from the store.
  static const _storePackage = 'com.android.vending';

  final bool _isRelease;
  final _events = StreamController<ReviewEvent>.broadcast();
  late final _tapGuard = DebugTapGuard(_now);

  ReviewRules _rules = const ReviewRules();
  ReviewStateStore _store = const SharedPreferencesReviewStore();
  ReviewEngine _engine = const MethodChannelReviewEngine();
  ReviewClock _clock = const ReviewClock();
  ReviewDebug _debug = const ReviewDebug();

  ReviewState _state = const ReviewState();
  AppInfo? _appInfo;
  String _version = '';
  bool _isReady = false;
  bool _requestedThisSession = false;

  Future<void>? _initialization;
  Future<ReviewOutcome>? _pendingRequest;
  Future<void> _lastWrite = Future.value();

  /// What the plugin does, for analytics. Listen before [init] to miss nothing.
  Stream<ReviewEvent> get events => _events.stream;

  /// What the plugin remembers, for debugging. Empty until [init] completes.
  ReviewState get state => _state;

  /// Loads the saved state and counts a launch.
  ///
  /// Call it once, at startup. Other calls in the same session do nothing, and
  /// their arguments are ignored. Before `runApp()`, call
  /// `WidgetsFlutterBinding.ensureInitialized()` first.
  Future<void> init({
    ReviewRules rules = const ReviewRules(),
    ReviewStateStore store = const SharedPreferencesReviewStore(),
    ReviewEngine engine = const MethodChannelReviewEngine(),
    ReviewClock clock = const ReviewClock(),
    ReviewDebug debug = const ReviewDebug(),
  }) => _initialization ??= () {
    _rules = rules;
    _store = store;
    _engine = engine;
    _clock = clock;
    _debug = debug;
    assert(() {
      _tapGuard.start();
      return true;
    }(), 'always true');
    return _load();
  }();

  Future<void> _load() async {
    final (saved, appInfo) = await (
      _attempt(() => _store.load()),
      _attempt(() => _engine.getAppInfo()),
    ).wait;
    final state = saved ?? const ReviewState();
    _appInfo = appInfo;
    _version = _versionOf(appInfo) ?? state.lastVersion ?? 'unknown';
    _isReady = true;
    _update(state.launched(at: _now(), version: _version));
    _emit(ReviewLaunchCounted(_state.launchCount));
  }

  static String? _versionOf(AppInfo? appInfo) {
    if (appInfo == null) return null;
    final AppInfo(:versionName, :versionCode) = appInfo;
    return versionName.isEmpty ? '$versionCode' : versionName;
  }

  /// Counts a significant event: something went well for the user.
  ///
  /// The [name] is only used in [events], for analytics.
  void logEvent([String? name]) => _whenReady(() {
    _update(_state.withEvent());
    _emit(ReviewSignificantEventLogged(name, _state.significantEvents));
  });

  /// Refuses every request for [duration], for example after a crash.
  ///
  /// A longer pause that is already set stays in place.
  void suppressFor(Duration duration) =>
      _whenReady(() => _update(_state.suppressed(until: _now().add(duration))));

  /// Tells whether a request is allowed now, and every reason if it is not.
  ///
  /// It sends nothing. It does not tell whether the store is available, which
  /// is only checked by [requestIfEligible].
  Eligibility checkEligibility() {
    if (!_isReady) {
      return const Eligibility([IneligibilityReason.notInitialized]);
    }
    final now = _now();
    return Eligibility(
      evaluateRules(
        rules: _rules,
        state: _state,
        now: now,
        installedAt: _appInfo?.firstInstallTime ?? _state.firstSeenAt ?? now,
        version: _version,
        requestedThisSession: _requestedThisSession,
      ),
      isForced: _debug.forceEligible && !_isRelease,
    );
  }

  /// Asks the store for a review, if the rules allow it.
  ///
  /// Call it at a quiet point of the user journey, and then carry on whatever
  /// the outcome is. The store never tells whether the card was shown.
  ///
  /// **Never call it from a button**: the store may show nothing. Use
  /// [openStoreListing] there. Debug builds report an error when it is called
  /// less than a second after a tap.
  ///
  /// A failed request does not count: the rules allow another one.
  Future<ReviewOutcome> requestIfEligible() {
    assert(() {
      _tapGuard.check();
      return true;
    }(), 'always true');
    return _pendingRequest ??= _request().whenComplete(() {
      _pendingRequest = null;
    });
  }

  Future<ReviewOutcome> _request() async {
    await _initialization;
    final eligibility = checkEligibility();
    if (!eligibility.isEligible) {
      _emit(ReviewRequestRefused(eligibility.reasons));
      return ReviewNotEligible(eligibility.reasons);
    }
    try {
      if (!await _engine.isAvailable()) {
        return _unavailable(
          _appInfo?.installerPackage == _storePackage
              ? ReviewUnavailableReason.noStore
              : ReviewUnavailableReason.notInstalledFromStore,
        );
      }
      await _send();
    } on ReviewEngineException catch (error, stackTrace) {
      return error.code == ReviewEngineErrorCode.noActivity
          ? _unavailable(ReviewUnavailableReason.noActivity)
          : _failed(error, stackTrace);
    } on Object catch (error, stackTrace) {
      return _failed(error, stackTrace);
    }
    _emit(ReviewRequestSent(_version));
    return const ReviewRequested();
  }

  /// Counts the request before sending it, in case the app is closed while the
  /// store is in front. A failed request is then uncounted.
  Future<void> _send() async {
    final before = _state;
    _requestedThisSession = true;
    _update(_state.requested(at: _now(), version: _version));
    try {
      await _engine.requestReview();
    } on Object {
      _requestedThisSession = false;
      _update(_state.withoutRequest(before));
      rethrow;
    }
  }

  ReviewOutcome _unavailable(ReviewUnavailableReason reason) {
    _emit(ReviewRequestUnavailable(reason));
    return ReviewUnavailable(reason);
  }

  ReviewOutcome _failed(Object error, StackTrace stackTrace) {
    _emit(ReviewErrorOccurred(error, stackTrace));
    return ReviewFailed(error);
  }

  /// Opens the page of the app in the store. Made for a "Rate the app" button.
  ///
  /// Returns whether something could be opened. It works before [init].
  Future<bool> openStoreListing() async =>
      await _attempt(() => _engine.openStoreListing()) ?? false;

  /// Forgets everything, as if the app had just been installed.
  ///
  /// Only for debugging and tests.
  Future<void> reset() async {
    await _initialization;
    _state = const ReviewState();
    _requestedThisSession = false;
    await _write(() => _store.clear());
  }

  /// Runs [action] now, or as soon as [init] completes.
  void _whenReady(void Function() action) {
    if (_isReady) return action();
    final initialization = _initialization;
    if (initialization != null) {
      unawaited(initialization.then((_) => action()));
      return;
    }
    _emit(
      ReviewErrorOccurred(
        StateError('Call KitoAppReview.instance.init() first.'),
        StackTrace.current,
      ),
    );
  }

  void _update(ReviewState state) {
    _state = state;
    unawaited(_write(() => _store.save(state)));
  }

  /// Runs [write] after the previous one, so that the last state wins.
  Future<void> _write(Future<void> Function() write) =>
      _lastWrite = _lastWrite.then((_) => _attempt(write));

  /// Runs [action], and turns an error into an event and a `null`.
  Future<T?> _attempt<T>(Future<T?> Function() action) async {
    try {
      return await action();
    } on Object catch (error, stackTrace) {
      _emit(ReviewErrorOccurred(error, stackTrace));
      return null;
    }
  }

  void _emit(ReviewEvent event) {
    _events.add(event);
    if (_debug.logToConsole) debugPrint('[kito_app_review] $event');
  }

  DateTime _now() => _clock.now().toUtc();
}
