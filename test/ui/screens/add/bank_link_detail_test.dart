import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/screens/add/add_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_link_setup.dart';
import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<AppDatabase> _pumpEdit(
  WidgetTester tester,
  String label, {
  bool withBankRows = true,
  bool viaOperations = false,
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  await tester.runAsync(() => linkDemoToBank(db, withBankRows: withBankRows));
  await pumpApp(tester, database: db);
  await _settle(tester);
  if (viaOperations) {
    await tester.tap(find.byKey(const Key('home.operations.all')));
    await _settle(tester);
  }
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
  expect(_inAdd("Modifier l'opération"), findsOneWidget);
  return db;
}

Finder _inAdd(String text, {bool partial = false}) => find.descendant(
  of: find.byType(AddScreen),
  matching: partial ? find.textContaining(text) : find.text(text),
);

Future<TransactionRow> _row(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async => (await tester.runAsync(
  () => (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle(),
))!;

void main() {
  testWidgets('Carrefour City (matched): the card shows the raw label, the '
      'booking delay, the reference and the bank amount', (tester) async {
    await _pumpEdit(tester, 'Carrefour City');

    expect(_inAdd('Liée à la banque'), findsOneWidget);
    expect(_inAdd('Votre saisie est liée à cette transaction'), findsOneWidget);
    expect(_inAdd(carrefourRawLabel), findsOneWidget);
    expect(_inAdd('Passée à la banque', partial: true), findsOneWidget);
    expect(_inAdd('(+2 j)', partial: true), findsOneWidget);
    expect(_inAdd('Réf. $carrefourRef', partial: true), findsOneWidget);
    expect(_inAdd('−23,40\u00A0€'), findsWidgets);
    expect(
      _inAdd(
        'Le montant vient du relevé : la banque fait foi. La date reste la '
        'vôtre, la banque passe souvent les opérations avec retard.',
      ),
      findsOneWidget,
    );
    expect(_inAdd('Modifier quand même'), findsOneWidget);
  });

  testWidgets('Navigo (bank): the subtitle says it was created from the '
      'statement', (tester) async {
    await _pumpEdit(tester, 'Navigo', viaOperations: true);

    expect(_inAdd('Liée à la banque'), findsOneWidget);
    expect(_inAdd('Créée depuis le relevé bancaire'), findsOneWidget);
    expect(_inAdd(navigoRawLabel), findsOneWidget);
    expect(_inAdd('Réf. $navigoRef', partial: true), findsOneWidget);
  });

  testWidgets('a manual entry shows no bank card', (tester) async {
    await _pumpEdit(tester, 'Boulangerie');

    expect(_inAdd('Liée à la banque'), findsNothing);
    expect(_inAdd('Modifier quand même'), findsNothing);
  });

  testWidgets('a bank-source entry without bankReference shows no card: the '
      'card follows the reference, not the source', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(
      () => DriftTransactionRepository(db).add(
        Transaction(
          id: 'tx-bank-free',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 11, 26),
          amount: const Money(-1800),
          categoryId: 'cat-restaurants',
          label: 'Brasserie du coin',
          source: TransactionSource.bank,
        ),
      ),
    );
    await pumpApp(tester, database: db);
    await _settle(tester);
    await tester.tap(find.byKey(const Key('home.operations.all')));
    await _settle(tester);
    await tester.tap(find.text('Brasserie du coin').first);
    await tester.pumpAndSettle();

    expect(_inAdd("Modifier l'opération"), findsOneWidget);
    expect(find.byKey(const Key('edit.bankBanner')), findsNothing);
    expect(_inAdd('Liée à la banque'), findsNothing);
  });

  testWidgets('the card shows the chain, never the certified seal', (
    tester,
  ) async {
    await _pumpEdit(tester, 'Carrefour City');

    expect(find.byKey(const Key('edit.bankBanner')), findsOneWidget);
    expect(find.byIcon(Icons.verified_outlined), findsNothing);
    expect(_inAdd('Validée par la banque'), findsNothing);
  });

  testWidgets('bank transaction not found: the card keeps the title and the '
      'reference only', (tester) async {
    await _pumpEdit(tester, 'Carrefour City', withBankRows: false);

    expect(_inAdd('Liée à la banque'), findsOneWidget);
    expect(_inAdd('Réf. $carrefourRef', partial: true), findsOneWidget);
    expect(_inAdd(carrefourRawLabel), findsNothing);
    expect(_inAdd('Passée à la banque', partial: true), findsNothing);
  });

  testWidgets('English: the card title and subtitle are translated', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(() => linkDemoToBank(db));
    await pumpApp(tester, database: db, locale: const Locale('en'));
    await _settle(tester);
    await tester.tap(find.text('Carrefour City').first);
    await tester.pumpAndSettle();

    expect(_inAdd('Validated by the bank'), findsNothing);
    expect(_inAdd('Your entry is linked to this transaction'), findsOneWidget);
    expect(_inAdd('Edit anyway'), findsOneWidget);
  });

  testWidgets('without unlocking, the date of a matched entry can be changed '
      'and saved, with no alert', (tester) async {
    final db = await _pumpEdit(tester, 'Carrefour City');

    expect(
      tester.widget<TextField>(find.byKey(const Key('add.amount'))).readOnly,
      isTrue,
    );
    await tester.tap(find.byKey(const Key('add.date')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await _settle(tester);

    expect(find.byType(AlertDialog), findsNothing);
    final row = await _row(tester, db, 'tx-09');
    expect(row.date, DateTime(2026, 11, 20));
    expect(row.amount, -2340);
  });
}
