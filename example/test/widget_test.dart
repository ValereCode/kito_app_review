import 'package:flutter_test/flutter_test.dart';
import 'package:kito_app_review_example/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the demo screen with a disabled debug card', (
    tester,
  ) async {
    await tester.pumpWidget(const DemoApp());

    expect(find.text('kito_app_review — démo'), findsOneWidget);

    final card = find.widgetWithText(ListTile, 'Panneau de debug — bientôt');
    expect(card, findsOneWidget);
    expect(tester.widget<ListTile>(card).enabled, isFalse);

    final context = tester.element(find.byType(DemoScreen));
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
