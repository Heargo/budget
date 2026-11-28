import 'package:budget/application/providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/import_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Amounts as French literals: U+202F thousands separator, U+00A0 before €.
// sample.mmbackup on the demo: "Principal" (old balance 1 234,56 €) is a new
// account; matched to the demo current account (balance 2 148,62 € here), the
// import adds 1 782,51 € of movements: 3 931,13 € after it.
const _legacyBalance = '1 234,56 €';
const _balanceAfter = '3 931,13 €';
const _livretBalance = '150,00 €';

Future<void> _openSettingsAndImport(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.data.import')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('settings.data.import')));
  await tester.pumpAndSettle();
}

Future<FakeFileGateway> _openSheet(
  WidgetTester tester,
  FakeFileGateway gateway,
) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    overrides: [fileGatewayProvider.overrideWithValue(gateway)],
  );
  await _openSettingsAndImport(tester);
  return gateway;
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

Future<void> _showAccount(WidgetTester tester, String name) async {
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
  expect(find.text(name), findsOneWidget);
}

void main() {
  testWidgets('the Données row is "Importer depuis une autre app" and opens '
      'the picker without any extension filter', (tester) async {
    final gateway = await _openSheet(tester, sampleBackupGateway());

    expect(find.text('Importer un tableur'), findsNothing);
    expect(gateway.pickRequests, hasLength(1));
    expect(gateway.pickRequests.single, isEmpty);
  });

  testWidgets('a backup opens the backup preview: name, numbers, period and '
      'regular payments', (tester) async {
    await _openSheet(tester, sampleBackupGateway());

    expect(find.text('Importer depuis une autre app'), findsWidgets);
    expect(find.text('sample.mmbackup'), findsOneWidget);
    expect(find.text('4 dépenses · 1 revenu · 2 virements'), findsOneWidget);
    expect(
      _in('import.period', 'Du 15 oct. 2026 au 20 nov. 2026'),
      findsOneWidget,
    );
    expect(_in('import.scheduled', '2 paiements réguliers'), findsOneWidget);
    expect(
      _in('import.uncategorized', '1 opération sans catégorie'),
      findsOneWidget,
    );
    expect(find.text('Importer 7 opérations'), findsOneWidget);
  });

  testWidgets('accounts and categories show their match; the inactive empty '
      'account is not listed; rejected rows are folded', (tester) async {
    await _openSheet(tester, sampleBackupGateway());

    expect(_in('import.account.Principal', 'Nouveau compte'), findsOneWidget);
    expect(_in('import.account.Livret Test', 'Nouveau compte'), findsOneWidget);
    expect(find.byKey(const Key('import.account.Vieux compte')), findsNothing);
    expect(
      _in('import.category.Nourriture', 'Nouvelle catégorie'),
      findsOneWidget,
    );
    expect(
      _in('import.category.Deplacements', 'Nouvelle catégorie'),
      findsOneWidget,
    );
    expect(_in('import.category.Paie', 'Nouvelle catégorie'), findsOneWidget);
    expect(_in('import.rejected', '1'), findsOneWidget);
  });

  testWidgets('no balance switch while every account is new', (tester) async {
    await _openSheet(tester, sampleBackupGateway());

    expect(find.text('sample.mmbackup'), findsOneWidget);
    expect(find.byKey(const Key('import.adjustOpening')), findsNothing);
    expect(find.text("Ajuster le solde d'ouverture"), findsNothing);
  });

  testWidgets('matching an existing account shows the gap and the "Ajuster le '
      'solde d\'ouverture" switch', (tester) async {
    await _openSheet(tester, sampleBackupGateway());

    await _matchPrincipalToCurrentAccount(tester);

    expect(_in('import.balanceGap.Principal', _legacyBalance), findsOneWidget);
    expect(_in('import.balanceGap.Principal', _balanceAfter), findsOneWidget);
    expect(find.text("Ajuster le solde d'ouverture"), findsOneWidget);
    expect(find.byKey(const Key('import.adjustOpening')), findsOneWidget);
  });

  testWidgets('Importer: message, home, then the created account carries the '
      'balance of the old app in Comptes', (tester) async {
    await _openSheet(tester, sampleBackupGateway());

    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();

    expect(find.text('7 opérations importées'), findsOneWidget);
    expect(find.byKey(const Key('settings.back')), findsNothing);
    await _showAccount(tester, 'Livret Test');
    expect(find.text(_livretBalance), findsOneWidget);
    expect(find.text(_legacyBalance), findsOneWidget);
  });

  testWidgets('with the switch off, the existing account keeps its opening '
      'balance: it shows the balance after the import', (tester) async {
    await _openSheet(tester, sampleBackupGateway());
    await _matchPrincipalToCurrentAccount(tester);

    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();

    await _showAccount(tester, 'Compte courant');
    expect(find.text(_balanceAfter), findsOneWidget);
    expect(find.text(_legacyBalance), findsNothing);
  });

  testWidgets('with the switch on, the existing account shows the balance of '
      'the old app', (tester) async {
    await _openSheet(tester, sampleBackupGateway());
    await _matchPrincipalToCurrentAccount(tester);
    await tester.tap(find.byKey(const Key('import.adjustOpening')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();

    await _showAccount(tester, 'Compte courant');
    expect(find.text(_legacyBalance), findsOneWidget);
    expect(find.text(_balanceAfter), findsNothing);
  });

  testWidgets('a second import of the same backup offers "0 opération à '
      'importer" and counts the already imported', (tester) async {
    await _openSheet(tester, sampleBackupGateway());
    await tester.tap(find.text('Importer 7 opérations'));
    await tester.pumpAndSettle();

    await _openSettingsAndImport(tester);

    expect(find.text('0 opération à importer'), findsOneWidget);
    expect(_in('import.alreadyImported', '7 déjà importées'), findsOneWidget);
  });

  testWidgets('a file that is neither a workbook nor a backup shows "Fichier '
      'non reconnu" and offers no import', (tester) async {
    await _openSheet(tester, unknownFileGateway());

    expect(_in('import.error', 'Fichier non reconnu'), findsOneWidget);
    expect(find.byKey(const Key('import.confirm')), findsNothing);
  });

  testWidgets('a workbook still opens the spreadsheet preview', (tester) async {
    await _openSheet(tester, sampleImportGateway());

    expect(find.text('sample.xlsx'), findsOneWidget);
    expect(find.text('Importer 15 opérations'), findsOneWidget);
    expect(find.byKey(const Key('import.adjustOpening')), findsNothing);
  });
}
