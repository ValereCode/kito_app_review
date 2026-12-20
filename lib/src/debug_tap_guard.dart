import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';

/// Reports a review request made right after a tap. Only for debug builds.
///
/// The store policy forbids a button that asks for a review.
class DebugTapGuard {
  /// Creates a guard that reads the time from [now].
  new(this.now);

  /// The delay after a tap during which a request looks like a button.
  static const window = Duration(seconds: 1);

  /// Gives the current time.
  final DateTime Function() now;

  Offset _downPosition = Offset.zero;
  DateTime? _lastTapAt;

  /// Starts listening to taps, if the app has a binding to listen to.
  void start() {
    if (BindingBase.debugBindingType() == null) return;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  void _onPointer(PointerEvent event) {
    switch (event) {
      // A button calls its `onPressed` before this route sees the finger go up,
      // so the tap counts as soon as the finger is down.
      case PointerDownEvent():
        _downPosition = event.position;
        _lastTapAt = now();
      case PointerUpEvent() when _lastTapAt != null:
        _lastTapAt = now();
      // A scroll is not a tap.
      case PointerMoveEvent()
          when (event.position - _downPosition).distance > kTouchSlop:
        _lastTapAt = null;
      case PointerCancelEvent():
        _lastTapAt = null;
    }
  }

  /// Reports an error if the last tap is too recent.
  void check() {
    final lastTapAt = _lastTapAt;
    if (lastTapAt == null || now().difference(lastTapAt) >= window) return;
    FlutterError.reportError(
      FlutterErrorDetails(
        library: 'kito_app_review',
        exception: FlutterError.fromParts([
          ErrorSummary(
            'requestIfEligible() was called less than a second after a tap.',
          ),
          ErrorDescription(
            'The store policy forbids a button that asks for a review: the '
            'store may show nothing, and the button would look broken.',
          ),
          ErrorHint(
            'Call requestIfEligible() at a quiet point of the user journey. '
            'For a "Rate the app" button, call openStoreListing().',
          ),
        ]),
      ),
    );
  }
}
