import 'dart:async';

import 'package:kito_app_review/kito_app_review.dart';
import 'package:kito_app_review_example/diagnostic_screen.dart';
import 'package:material_ui/material_ui.dart';

/// How long the fake export takes.
const exportDuration = Duration(seconds: 2);

/// A small app that uses the plugin as a real app should, with a debug panel.
class DemoScreen extends StatefulWidget {
  /// Creates the screen.
  const DemoScreen({required this.review, super.key, this.now = DateTime.now});

  /// The plugin, already initialized.
  final KitoAppReview review;

  /// Gives the time shown in the log.
  final DateTime Function() now;

  @override
  State<DemoScreen> createState() => _DemoScreenState();
}

class _DemoScreenState extends State<DemoScreen> {
  late final StreamSubscription<ReviewEvent> _subscription;
  final _log = <String>[];
  bool _exporting = false;
  int _exports = 0;

  KitoAppReview get _review => widget.review;

  @override
  void initState() {
    super.initState();
    _subscription = _review.events.listen(_onEvent);
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }

  void _onEvent(ReviewEvent event) {
    if (!mounted) return;
    final time = widget.now().toIso8601String().substring(11, 19);
    setState(() => _log.insert(0, '$time  ${describeEvent(event)}'));
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    await Future<void>.delayed(exportDuration);
    if (!mounted) return;
    setState(() {
      _exporting = false;
      _exports++;
    });

    // Something went well: it counts as a significant event.
    _review.logEvent('export_success');

    // The export is over and nothing else is going on: a quiet point of the
    // journey. The plugin decides whether it is time to ask. Whatever the
    // outcome, the app carries on and shows nothing about it.
    await _review.requestIfEligible();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('kito_app_review'),
        actions: [
          IconButton(
            tooltip: 'Diagnostic natif',
            icon: const Icon(Icons.build_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const DiagnosticScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Section(
              title: 'Ton app',
              children: [
                const Text(
                  'Chaque export réussi compte comme un moment positif. À la '
                  "fin de l'export, l'app demande une note si les règles le "
                  'permettent.',
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _exporting ? null : _export,
                  child: const Text('Exporter une photo'),
                ),
                if (_exporting) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ] else if (_exports > 0) ...[
                  const SizedBox(height: 8),
                  Text('Photos exportées : $_exports'),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Un bouton « Noter l’app » ouvre la fiche du Play Store. Il '
                  'ne lance jamais la carte de notation.',
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _review.openStoreListing,
                  child: const Text('Noter l’app'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _DebugPanel(review: _review, log: _log, onChanged: _refresh),
          ],
        ),
      ),
    );
  }

  void _refresh() => setState(() {});
}

class _DebugPanel extends StatelessWidget {
  const _DebugPanel({
    required this.review,
    required this.log,
    required this.onChanged,
  });

  final KitoAppReview review;
  final List<String> log;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final state = review.state;
    final eligibility = review.checkEligibility();
    return _Section(
      title: 'Panneau de debug',
      children: [
        Text(
          eligibility.isEligible
              ? 'Éligible : la prochaine demande partira.'
              : 'Pas éligible :',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final reason in eligibility.reasons)
          Text('• ${describeReason(reason)}'),
        const SizedBox(height: 8),
        _Value('Lancements', state.launchCount),
        _Value(
          'Événements depuis la dernière demande',
          state.significantEvents,
        ),
        _Value('Première ouverture', _date(state.firstSeenAt)),
        _Value('Dernière demande', _date(state.lastRequestAt)),
        _Value('Demandes au total', state.totalRequests),
        _Value('Demandes par version', _versions(state.requestsByVersion)),
        _Value('Suspendu jusqu’au', _date(state.suppressedUntil)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () {
                review.logEvent('debug');
                onChanged();
              },
              child: const Text('Ajouter un événement'),
            ),
            OutlinedButton(
              onPressed: () {
                review.suppressFor(const Duration(days: 1));
                onChanged();
              },
              child: const Text('Suspendre 1 jour'),
            ),
            OutlinedButton(
              onPressed: () async {
                await review.reset();
                onChanged();
              },
              child: const Text('Tout réinitialiser'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Journal', style: Theme.of(context).textTheme.titleSmall),
        if (log.isEmpty) const Text('Aucun événement pour l’instant.'),
        for (final line in log)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(line)),
      ],
    );
  }

  static String? _date(DateTime? date) =>
      date?.toLocal().toString().substring(0, 16);

  static String? _versions(Map<String, int> requests) => requests.isEmpty
      ? null
      : [for (final MapEntry(:key, :value) in requests.entries) '$key : $value']
            .join(', ');
}

/// Describes a refusal reason for the debug panel.
String describeReason(IneligibilityReason reason) => switch (reason) {
  IneligibilityReason.notInitialized => '`init()` n’a pas été appelé',
  IneligibilityReason.suppressed => 'demandes suspendues',
  IneligibilityReason.alreadyRequestedThisSession =>
    'déjà une demande dans cette session',
  IneligibilityReason.tooFewLaunches => 'pas assez de lancements',
  IneligibilityReason.tooFewDaysSinceInstall => 'installée trop récemment',
  IneligibilityReason.tooFewSignificantEvents =>
    'pas assez d’événements significatifs',
  IneligibilityReason.cooldownActive => 'dernière demande trop récente',
  IneligibilityReason.versionCapReached => 'plafond atteint pour cette version',
  IneligibilityReason.totalCapReached => 'plafond total atteint',
};

/// Describes an event for the log of the debug panel.
String describeEvent(ReviewEvent event) => switch (event) {
  ReviewLaunchCounted(:final launchCount) => 'lancement n° $launchCount',
  ReviewSignificantEventLogged(:final name, :final count) =>
    'événement « ${name ?? 'sans nom'} » ($count depuis la dernière demande)',
  ReviewRequestSent() =>
    'demande envoyée au Play Store (affichage de la carte inconnu)',
  ReviewRequestRefused(:final reasons) =>
    'demande refusée : ${reasons.map(describeReason).join(', ')}',
  ReviewRequestUnavailable(:final reason) =>
    'demande impossible : ${describeUnavailable(reason)}',
  ReviewErrorOccurred(:final error) => 'erreur : $error',
};

/// Describes why the device does not allow a request.
String describeUnavailable(ReviewUnavailableReason reason) => switch (reason) {
  ReviewUnavailableReason.noStore => 'Play Store absent',
  ReviewUnavailableReason.notInstalledFromStore =>
    'app non installée par le Play Store',
  ReviewUnavailableReason.noActivity => 'aucun écran visible',
};

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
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
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: Text(name)),
          Expanded(
            flex: 2,
            child: Text('${value ?? '—'}', textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}
