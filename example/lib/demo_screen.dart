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
            tooltip: 'Native diagnostics',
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
              title: 'Your app',
              children: [
                const Text(
                  'Each successful export counts as a positive moment. When '
                  'the export ends, the app asks for a rating if the rules '
                  'allow it.',
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _exporting ? null : _export,
                  child: const Text('Export a photo'),
                ),
                if (_exporting) ...[
                  const SizedBox(height: 8),
                  const LinearProgressIndicator(),
                ] else if (_exports > 0) ...[
                  const SizedBox(height: 8),
                  Text('Photos exported: $_exports'),
                ],
                const SizedBox(height: 16),
                const Text(
                  'A "Rate the app" button opens the Play Store listing. It '
                  'never launches the review card.',
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _review.openStoreListing,
                  child: const Text('Rate the app'),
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
      title: 'Debug panel',
      children: [
        Text(
          eligibility.isEligible
              ? 'Eligible: the next request will go out.'
              : 'Not eligible:',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final reason in eligibility.reasons)
          Text('• ${describeReason(reason)}'),
        const SizedBox(height: 8),
        _Value('Launches', state.launchCount),
        _Value('Events since the last request', state.significantEvents),
        _Value('First opened', _date(state.firstSeenAt)),
        _Value('Last request', _date(state.lastRequestAt)),
        _Value('Total requests', state.totalRequests),
        _Value('Requests per version', _versions(state.requestsByVersion)),
        _Value('Paused until', _date(state.suppressedUntil)),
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
              child: const Text('Add an event'),
            ),
            OutlinedButton(
              onPressed: () {
                review.suppressFor(const Duration(days: 1));
                onChanged();
              },
              child: const Text('Pause for 1 day'),
            ),
            OutlinedButton(
              onPressed: () async {
                await review.reset();
                onChanged();
              },
              child: const Text('Reset everything'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Log', style: Theme.of(context).textTheme.titleSmall),
        if (log.isEmpty) const Text('No events yet.'),
        for (final line in log)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(line)),
      ],
    );
  }

  static String? _date(DateTime? date) =>
      date?.toLocal().toString().substring(0, 16);

  static String? _versions(Map<String, int> requests) => requests.isEmpty
      ? null
      : [for (final MapEntry(:key, :value) in requests.entries) '$key: $value']
            .join(', ');
}

/// Describes a refusal reason for the debug panel.
String describeReason(IneligibilityReason reason) => switch (reason) {
  IneligibilityReason.notInitialized => '`init()` was not called',
  IneligibilityReason.suppressed => 'requests paused',
  IneligibilityReason.alreadyRequestedThisSession =>
    'already one request in this session',
  IneligibilityReason.tooFewLaunches => 'not enough launches',
  IneligibilityReason.tooFewDaysSinceInstall => 'installed too recently',
  IneligibilityReason.tooFewSignificantEvents =>
    'not enough significant events',
  IneligibilityReason.cooldownActive => 'last request too recent',
  IneligibilityReason.versionCapReached => 'cap reached for this version',
  IneligibilityReason.totalCapReached => 'total cap reached',
};

/// Describes an event for the log of the debug panel.
String describeEvent(ReviewEvent event) => switch (event) {
  ReviewLaunchCounted(:final launchCount) => 'launch #$launchCount',
  ReviewSignificantEventLogged(:final name, :final count) =>
    'event "${name ?? 'unnamed'}" ($count since the last request)',
  ReviewRequestSent() =>
    'request sent to the Play Store (card display unknown)',
  ReviewRequestRefused(:final reasons) =>
    'request refused: ${reasons.map(describeReason).join(', ')}',
  ReviewRequestUnavailable(:final reason) =>
    'request not possible: ${describeUnavailable(reason)}',
  ReviewErrorOccurred(:final error) => 'error: $error',
};

/// Describes why the device does not allow a request.
String describeUnavailable(ReviewUnavailableReason reason) => switch (reason) {
  ReviewUnavailableReason.noStore => 'no Play Store',
  ReviewUnavailableReason.notInstalledFromStore =>
    'app not installed by the Play Store',
  ReviewUnavailableReason.noActivity => 'no visible screen',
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
