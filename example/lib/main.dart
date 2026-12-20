import 'package:kito_app_review_example/diagnostic_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const DemoApp());
}

/// The kito_app_review demo app.
class DemoApp extends StatelessWidget {
  /// Creates the demo app.
  const DemoApp({super.key, this.home = const DiagnosticScreen()});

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
