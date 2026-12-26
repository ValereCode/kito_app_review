# kito_app_review

[![pub package](https://img.shields.io/pub/v/kito_app_review.svg)](https://pub.dev/packages/kito_app_review)

Shows the Google Play in-app review card at the right moment, under configurable rules, in strict compliance with Google's guidelines.

**Android only.** iOS is planned but not shipped yet.

> ### What this plugin will never do
>
> - **Ask a question before or during the card** ("Do you like the app?", "Would you give us 5 stars?"). Google forbids it.
> - **Filter for happy users** so that only they see the card. No API allows it.
> - **Trigger the card from a button.** Google's quota may already be reached, and the button would then do nothing. A "Rate the app" button must open the Play Store listing.
>
> See [Google's official guidelines](https://developer.android.com/guide/playcore/in-app-review).

## Features

- Google Play review card, through the Play In-App Review API and the plugin's own Kotlin code.
- Opens the Play Store listing, for a "Rate the app" button.
- Conservative, configurable rules: launches, days since install, positive moments, delay between requests, caps.
- Typed outcomes, and an event stream for analytics.
- No dependency other than `shared_preferences`.

## Installation

```yaml
dependencies:
  kito_app_review: ^0.1.0
```

Your app needs:

- Flutter 3.50 or later;
- Android Gradle Plugin 9 or later, with built-in Kotlin (`android.builtInKotlin=true`);
- Java 17 and `minSdk` 24 or later.

## Usage

Three calls are enough. The plugin decides on its own whether it is time to ask.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // At startup: loads the state and counts a launch.
  await KitoAppReview.instance.init();
  runApp(const MyApp());
}

// After a positive moment: a successful export, a finished level…
KitoAppReview.instance.logEvent('export_success');

// At a quiet point in the flow, never on a button.
final outcome = await KitoAppReview.instance.requestIfEligible();
```

Whatever the outcome, the app carries on normally and shows nothing about it. No method throws.

### "Rate the app" button

A button opens the Play Store listing. It never launches the review card.

```dart
TextButton(
  onPressed: KitoAppReview.instance.openStoreListing,
  child: const Text('Rate the app'),
)
```

In debug, an error is reported in the console if `requestIfEligible()` is called less than a second after a tap.

## Rules

A request goes out only if every condition holds. The defaults are deliberately conservative.

```dart
await KitoAppReview.instance.init(
  rules: const ReviewRules(
    minLaunches: 5,
    minDaysSinceInstall: 3,
    minSignificantEvents: 3,
    cooldown: Duration(days: 30),
    maxRequestsPerVersion: 1,
    maxRequestsTotal: 4,
  ),
);
```

| Condition | Default | Refusal reason |
| --- | --- | --- |
| `init()` was called | — | `notInitialized` |
| No pause in progress (`suppressFor`) | — | `suppressed` |
| No request yet in this session | 1 per session | `alreadyRequestedThisSession` |
| Launches ≥ `minLaunches` | 5 | `tooFewLaunches` |
| Days since install ≥ `minDaysSinceInstall` | 3 | `tooFewDaysSinceInstall` |
| Events since the last request ≥ `minSignificantEvents` | 3 | `tooFewSignificantEvents` |
| Time since the last request ≥ `cooldown` | 30 days | `cooldownActive` |
| Requests for this version < `maxRequestsPerVersion` | 1 | `versionCapReached` |
| Total requests < `maxRequestsTotal` | 4 | `totalCapReached` |

Good to know:

- A launch is one call to `init()` per process. Coming back from the background does not count.
- Events start again from zero after each request sent.
- The version is the app's `versionName`, or its `versionCode` if the name is empty.
- A failed request does not count: the rules allow another one.
- `checkEligibility()` returns every refusal reason, without sending anything.

### Pausing requests

After an error or a negative moment, block every request for a while. A longer pause already in progress is kept.

```dart
KitoAppReview.instance.suppressFor(const Duration(days: 7));
```

## Outcomes

`requestIfEligible()` returns a `ReviewOutcome`. Google never tells whether the card appeared or whether the user left a review, so no outcome claims either.

| Outcome | Meaning |
| --- | --- |
| `ReviewRequested` | The request was sent to the Play Store. |
| `ReviewNotEligible(reasons)` | The rules refuse the request, for all of these reasons. |
| `ReviewUnavailable(reason)` | The rules allow it, but the device does not: `noStore`, `notInstalledFromStore` or `noActivity`. |
| `ReviewFailed(error)` | The Play Store returned an error. |

## Events

`events` describes everything the plugin does, for analytics. Subscribe before `init()` so you miss nothing.

```dart
KitoAppReview.instance.events.listen((event) {
  switch (event) {
    case ReviewRequestSent(:final version):
      analytics.log('review_request_sent', {'version': version});
    case ReviewErrorOccurred(:final error):
      crashReporter.log(error);
    default:
      break;
  }
});
```

| Event | When |
| --- | --- |
| `ReviewLaunchCounted` | `init()` counted a launch. |
| `ReviewSignificantEventLogged` | `logEvent()` counted a positive moment. |
| `ReviewRequestSent` | A request was sent to the Play Store. |
| `ReviewRequestRefused` | The rules refused a request. |
| `ReviewRequestUnavailable` | The device does not allow the request. |
| `ReviewErrorOccurred` | Something failed; the plugin carries on. |

## Debug mode

```dart
await KitoAppReview.instance.init(
  debug: const ReviewDebug(forceEligible: true, logToConsole: true),
);
```

- `forceEligible` ignores the rules, but not Google's quota. It has no effect in release.
- `logToConsole` writes each event to the console.
- `state` returns the stored state, and `reset()` clears everything.

The [example app](example/lib/main.dart) has a debug panel: state, refusal reasons and an event log.

## Storage

The state lives in a single `shared_preferences` key, `kito_app_review.v1`. To use your app's own storage, implement `ReviewStateStore`:

```dart
await KitoAppReview.instance.init(store: MyReviewStateStore());
```

An unreadable state is replaced by an empty one, with a `ReviewErrorOccurred` event.

## Testing your app

`package:kito_app_review/testing.dart` provides a fake Play Store, an in-memory store and a clock that you move forward.

```dart
final engine = FakeReviewEngine();
final clock = FakeReviewClock(DateTime.utc(2026));
final review = KitoAppReview.forTesting();
await review.init(
  store: MemoryReviewStateStore(),
  engine: engine,
  clock: clock,
);

clock.advance(const Duration(days: 30));
expect(await review.requestIfEligible(), isA<ReviewNotEligible>());
```

Debug mode reports any call to `requestIfEligible()` less than a second after a tap. If your widget test simulates a task started by a tap, such as an export, advance `clock` by that task's duration, as real time would.

## Testing the card on a real phone

The card can only appear for an app installed from Google Play.

| Install channel | Card | Review submission | Google's quota |
| --- | --- | --- | --- |
| `flutter run` or `adb` | no | no | not applicable |
| Internal app sharing | yes | no, the submit button is disabled | Google recommends this channel to avoid it |
| Internal test track | yes | no documented block | not enforced |
| Production | up to Google | yes, as a public review | enforced, value not published |

1. Make the app available on at least the internal test track of the Play Console.
2. Install it from the Play Store, through that track or through internal app sharing.
3. Reach a point where the rules are met: `checkEligibility()` and `forceEligible` help in debug.

If the card does not appear, check these first: has this account already reviewed the app? Is it the phone's primary account? Is the app in that account's Google Play library? The full guide, [doc/TESTING.md](doc/TESTING.md), gives the steps and the other causes.

## Limitations

- Google tells neither whether the card appeared nor whether the user left a rating.
- Google limits how often each user sees the card, and does not publish that quota.
- Only Google Play is supported, on Android.

## License

[MIT](LICENSE)
