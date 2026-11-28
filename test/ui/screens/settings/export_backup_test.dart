import 'package:budget/application/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/pump_app.dart';

Future<FakeFileGateway> _openSheet(
  WidgetTester tester, {
  bool saveResult = true,
}) async {
  final gateway = FakeFileGateway(saveResult: saveResult);
  await pumpApp(
    tester,
    overrides: [fileGatewayProvider.overrideWithValue(gateway)],
  );
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.data.export')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('settings.data.export')));
  await tester.pumpAndSettle();
  return gateway;
}

Finder _count(String name, String value) => find.descendant(
  of: find.byKey(Key('backup.count.$name')),
  matching: find.text(value),
);

void main() {
  testWidgets('the Données section lists three rows below Synchronisation', (
    tester,
  ) async {
    await pumpApp(
      tester,
      overrides: [fileGatewayProvider.overrideWithValue(FakeFileGateway())],
    );
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    for (final text in [
      'Données',
      'Exporter une sauvegarde',
      'Restaurer une sauvegarde',
      'Importer depuis une autre app',
    ]) {
      await tester.ensureVisible(find.text(text));
      expect(find.text(text), findsOneWidget);
    }

    expect(
      tester.getTopLeft(find.text('Données')).dy,
      greaterThan(tester.getTopLeft(find.text('Synchronisation')).dy),
    );
  });

  testWidgets('the sheet shows the file name, the demo counts and the notice', (
    tester,
  ) async {
    await _openSheet(tester);

    expect(find.text('budget-2026-11-27.json'), findsOneWidget);
    expect(_count('accounts', '3'), findsOneWidget);
    expect(_count('categories', '11'), findsOneWidget);
    expect(_count('transactions', '14'), findsOneWidget);
    expect(_count('scheduledPayments', '12'), findsOneWidget);
    expect(_count('rules', '0'), findsOneWidget);
    expect(find.textContaining('"format": "budget-backup"'), findsOneWidget);
    expect(find.text('Sans les secrets bancaires'), findsOneWidget);
  });

  testWidgets('"Enregistrer le fichier" saves budget-2026-11-27.json as JSON', (
    tester,
  ) async {
    final gateway = await _openSheet(tester);

    await tester.tap(find.text('Enregistrer le fichier'));
    await tester.pumpAndSettle();

    expect(gateway.saved, hasLength(1));
    expect(gateway.saved.single.suggestedName, 'budget-2026-11-27.json');
    expect(gateway.saved.single.mimeType, 'application/json');
    expect(String.fromCharCodes(gateway.saved.single.bytes.take(1)), '{');
    expect(find.text('Sauvegarde enregistrée'), findsOneWidget);
  });

  testWidgets('a cancelled picker shows no success message', (tester) async {
    final gateway = await _openSheet(tester, saveResult: false);

    await tester.tap(find.text('Enregistrer le fichier'));
    await tester.pumpAndSettle();

    expect(gateway.saved, hasLength(1));
    expect(find.text('Sauvegarde enregistrée'), findsNothing);
  });
}
