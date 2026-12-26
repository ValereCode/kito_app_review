## 0.1.0

First public release.

- `KitoAppReview`: `init`, `logEvent`, `requestIfEligible`, `checkEligibility`, `suppressFor`, `openStoreListing`, `events`, `state` and `reset`. No method throws.
- `ReviewRules`: launches, days since install, significant events, delay between requests, per-version and total caps, one request per session.
- Typed outcomes (`ReviewOutcome`) and an event stream (`ReviewEvent`) for analytics.
- State stored with `shared_preferences`, or with your own `ReviewStateStore`. An unreadable state starts again from zero.
- A failed request does not count.
- `ReviewDebug`: ignore the rules (no effect in release) and write events to the console.
- In debug, an error is reported if `requestIfEligible()` is called less than a second after a tap.
- Android native bridge in Kotlin: availability, app info, Google Play review card and Play Store listing.
- R8 rule shipped with the plugin: without it, `review-ktx` 2.0.2 breaks release builds.
- `package:kito_app_review/testing.dart`: `FakeReviewEngine`, `MemoryReviewStateStore` and `FakeReviewClock`, for app tests.
- Example app with a debug panel.
