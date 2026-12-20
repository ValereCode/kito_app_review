import 'package:material_ui/material_ui.dart';

void main() {
  runApp(const DemoApp());
}

/// The kito_app_review demo app.
class DemoApp extends StatelessWidget {
  /// Creates the demo app.
  const DemoApp({super.key});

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
      home: const DemoScreen(),
    );
  }
}

/// The only screen of the demo, with a placeholder for the debug panel.
class DemoScreen extends StatelessWidget {
  /// Creates the demo screen.
  const DemoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('kito_app_review — démo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Card(
            child: ListTile(
              enabled: false,
              leading: Icon(Icons.bug_report_outlined),
              title: Text('Panneau de debug — bientôt'),
            ),
          ),
        ],
      ),
    );
  }
}
