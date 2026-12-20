import 'dart:async';

import 'package:kito_app_review/kito_app_review.dart';
import 'package:material_ui/material_ui.dart';

/// A developer screen that calls the native side directly, without any rule.
///
/// Do not copy it into a real app: see the warning at the top of the screen.
class DiagnosticScreen extends StatefulWidget {
  /// Creates the screen.
  const DiagnosticScreen({
    super.key,
    this.engine = const MethodChannelReviewEngine(),
    this.now = DateTime.now,
  });

  /// The engine to diagnose.
  final ReviewEngine engine;

  /// Gives the time shown in the log.
  final DateTime Function() now;

  @override
  State<DiagnosticScreen> createState() => _DiagnosticScreenState();
}

class _DiagnosticScreenState extends State<DiagnosticScreen> {
  bool? _available;
  AppInfo? _appInfo;
  final _log = <String>[];

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final available = await _call('isAvailable', widget.engine.isAvailable);
    final appInfo = await _call('getAppInfo', widget.engine.getAppInfo);
    if (!mounted) return;
    setState(() {
      _available = available;
      _appInfo = appInfo;
    });
  }

  /// Runs [call] and logs its result or its error code.
  Future<T?> _call<T>(
    String method,
    Future<T> Function() call, {
    String? success,
  }) async {
    T? value;
    String result;
    try {
      value = await call();
      result = success ?? '$value';
    } on ReviewEngineException catch (e) {
      result = 'erreur ${e.code.code} (${e.message})';
    }
    if (mounted) {
      final time = widget.now().toIso8601String().substring(11, 19);
      setState(() => _log.insert(0, '$time  $method → $result'));
    }
    return value;
  }

  @override
  Widget build(BuildContext context) {
    final info = _appInfo;
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnostic natif')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Warning(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _Value('isAvailable', _available),
                  _Value('versionName', info?.versionName),
                  _Value('versionCode', info?.versionCode),
                  _Value('firstInstallTime', info?.firstInstallTime.toLocal()),
                  _Value('installerPackage', info?.installerPackage),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _call(
                      'openStoreListing',
                      widget.engine.openStoreListing,
                    ),
                    child: const Text('Ouvrir la fiche Play Store'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => _call(
                      'requestReview',
                      widget.engine.requestReview,
                      success: 'flux terminé (affichage de la carte inconnu)',
                    ),
                    child: const Text('Lancer le flux natif (diagnostic)'),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Journal',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  for (final line in _log)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(line),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          'Diagnostic développeur. Dans une vraie app, ne jamais déclencher la '
          'notation depuis un bouton (règle Google Play) : utiliser '
          '`requestIfEligible()` à un moment du parcours, et '
          '`openStoreListing()` pour un bouton.',
          style: TextStyle(color: colors.onErrorContainer),
        ),
      ),
    );
  }
}

class _Value extends StatelessWidget {
  const _Value(this.name, this.value);

  final String name;
  final Object? value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(name)),
          Expanded(child: Text('${value ?? '—'}', textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
