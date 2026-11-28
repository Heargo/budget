import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';

Future<void> _openTab(WidgetTester tester, String tooltip, String title) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
  expect(find.text(title), findsOneWidget);
}

void main() {
  testWidgets('Comptes: the Retour button shows the home screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openTab(tester, 'Comptes', 'Mes comptes');

    await tester.tap(find.byTooltip('Retour'));
    await tester.pumpAndSettle();

    expect(find.text('Dépenses du mois'), findsOneWidget);
    expect(find.text('Mes comptes'), findsNothing);
  });

  testWidgets('the Retour button is a semantic button of at least 48 dp', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await _openTab(tester, 'Comptes', 'Mes comptes');

    final back = find.byTooltip('Retour');
    final size = tester.getSize(back);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    final node = tester.getSemantics(find.bySemanticsLabel('Retour'));
    expect(node, matchesSemantics(isButton: true, hasTapAction: true));
    handle.dispose();
  });

  testWidgets('system back from Statistiques shows the home screen', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openTab(tester, 'Statistiques', 'Statistiques');

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(find.text('Dépenses du mois'), findsOneWidget);
  });

  testWidgets('system back from Comptes shows the home screen', (tester) async {
    await pumpApp(tester);
    await _openTab(tester, 'Comptes', 'Mes comptes');

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(find.text('Dépenses du mois'), findsOneWidget);
  });

  testWidgets('system back from the home screen is not consumed', (
    tester,
  ) async {
    await pumpApp(tester);

    final handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isFalse);
  });
}
