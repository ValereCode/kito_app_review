import 'package:flutter/foundation.dart';
import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review_example/demo_screen.dart';
import 'package:material_ui/material_ui.dart';

/// Rules shortened for the demo, so that a tester does not wait three days.
///
/// In a real app, keep the careful defaults: `const ReviewRules()`.
const demoRules = ReviewRules(
  minLaunches: 2,
  minDaysSinceInstall: 0,
  minSignificantEvents: 2,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await KitoAppReview.instance.init(
    rules: demoRules,
    debug: const ReviewDebug(logToConsole: kDebugMode),
  );
  runApp(DemoApp(home: DemoScreen(review: KitoAppReview.instance)));
}

/// The kito_app_review demo app.
class DemoApp extends StatelessWidget {
  /// Creates the demo app.
  const DemoApp({required this.home, super.key});

  /// The first screen.
  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'kito_app_review',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
          brightness: Brightness.dark,
        ),
      ),
      home: home,
    );
  }
}
