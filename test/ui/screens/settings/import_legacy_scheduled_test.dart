import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/import_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Amounts as French literals: U+202F thousands separator, U+00A0 before €,
// U+2212 minus. sample.mmbackup on the demo: the rent "Loyer test" (monthly
// from 5 Jan, -650,00 €) is next due on 5 Dec; "Prime" is disabled.
const _rent = '−650,00 €';

Future<AppDatabase> _openSheet(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await pumpApp(
    tester,
    overrides: [fileGatewayProvider.overrideWithValue(sampleBackupGateway())],
  );
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.data.import')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('settings.data.import')));
  await tester.pumpAndSettle();
  return db;
}

Finder _in(String key, String text) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.textContaining(text),
);

Future<void> _matchPrincipalToCurrentAccount(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('import.account.Principal')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('import.choice.acc-current')));
  await tester.pumpAndSettle();
}

Future<List<String>> _importedIds(AppDatabase db) async => [
  for (final p in await DriftScheduledPaymentRepository(db).getAll())
    if (p.id.startsWith('imp-mm-')) p.id,
]..sort();

void main() {
  testWidgets('the preview counts the enabled payments and offers the '
      '"Importer les paiements désactivés" switch', (tester) async {
    await _openSheet(tester);

    expect(_in('import.scheduled', '1 paiement régulier'), findsOneWidget);
    expect(find.text('Importer les paiements désactivés'), findsOneWidget);
    expect(find.byKey(const Key('import.includeDisabled')), findsOneWidget);
  });

  testWidgets('turning the switch on counts the disabled payment too', (
    tester,
  ) async {
    await _openSheet(tester);

    await tester.tap(find.byKey(const Key('import.includeDisabled')));
    await tester.pumpAndSettle();

    expect(_in('import.scheduled', '2 paiements réguliers'), findsOneWidget);
  });

  testWidgets('Importer with the switch off writes only the enabled '
      'payment', (tester) async {
    final db = await _openSheet(tester);

    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();

    expect(await _importedIds(db), ['imp-mm-r1']);
  });

  testWidgets('Importer with the switch on writes the disabled payment '
      'too', (tester) async {
    final db = await _openSheet(tester);
    await tester.tap(find.byKey(const Key('import.includeDisabled')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();

    expect(await _importedIds(db), ['imp-mm-r1', 'imp-mm-r2']);
  });

  testWidgets('after the import the rent is in Comptes › Programmés of the '
      'matched account, due on 5 Dec', (tester) async {
    await _openSheet(tester);
    await _matchPrincipalToCurrentAccount(tester);

    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();

    final row = find.byKey(const Key('scheduled.imp-mm-r1'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(find.text('Programmés · Compte courant'), findsOneWidget);
    Finder inRow(String text) =>
        find.descendant(of: row, matching: find.text(text));
    expect(inRow('5'), findsOneWidget);
    expect(inRow('déc.'), findsOneWidget);
    expect(inRow('Loyer test'), findsOneWidget);
    expect(inRow('Prélèvement · chaque mois'), findsOneWidget);
    expect(inRow(_rent), findsOneWidget);
  });
}
