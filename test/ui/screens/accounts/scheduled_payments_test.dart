import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Amounts as French literals: U+202F thousands separator, U+00A0 before €,
// U+2212 minus; income is signed with a leading +.
const _salary = '+2 650,00 €';
const _insurance = '−54,20 €';
const _rent = '−890,00 €';
const _transferJoint = '−400,00 €';
const _savingsIncome = '+25,00 €';

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

Finder _row(String id) => find.byKey(Key('scheduled.$id'));

Finder _in(String id, String text) =>
    find.descendant(of: _row(id), matching: find.text(text));

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the current account lists its 9 scheduled payments under '
      '"Programmés · Compte courant", sorted by next due date', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester);
    await _openAccounts(tester);

    expect(find.text('Programmés · Compte courant'), findsOneWidget);
    // Next due: 30 Nov, 1 Dec (x2, demo order), 2, 3, 5, 12, 15, 18 Dec.
    final order = [
      'sp-01',
      'sp-02',
      'sp-03',
      'sp-04',
      'sp-05',
      'sp-06',
      'sp-07',
      'sp-08',
      'sp-09',
    ];
    final ys = [for (final id in order) tester.getTopLeft(_row(id)).dy];
    expect(ys, orderedEquals([...ys]..sort()));
    expect(ys.toSet(), hasLength(9));
  });

  testWidgets('Assurance auto: pastille 30 nov., "Prélèvement · chaque '
      'trimestre", −54,20 €', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);
    await _scrollTo(tester, _row('sp-01'));

    expect(_in('sp-01', '30'), findsOneWidget);
    expect(_in('sp-01', 'nov.'), findsOneWidget);
    expect(_in('sp-01', 'Assurance auto'), findsOneWidget);
    expect(_in('sp-01', 'Prélèvement · chaque trimestre'), findsOneWidget);
    expect(_in('sp-01', _insurance), findsOneWidget);
  });

  testWidgets('Salaire: pastille 1 déc., "Revenu · chaque mois", +2 650,00 €', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAccounts(tester);
    await _scrollTo(tester, _row('sp-02'));

    expect(_in('sp-02', '1'), findsOneWidget);
    expect(_in('sp-02', 'déc.'), findsOneWidget);
    expect(_in('sp-02', 'Salaire'), findsOneWidget);
    expect(_in('sp-02', 'Revenu · chaque mois'), findsOneWidget);
    expect(_in('sp-02', _salary), findsOneWidget);
  });

  testWidgets('Virement → Joint is a "Virement programmé · chaque mois" of '
      '−400,00 € and Loyer a "Prélèvement · chaque mois" of −890,00 €', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    await _scrollTo(tester, _row('sp-03'));
    expect(_in('sp-03', 'Virement → Joint'), findsOneWidget);
    expect(_in('sp-03', 'Virement programmé · chaque mois'), findsOneWidget);
    expect(_in('sp-03', _transferJoint), findsOneWidget);
    await _scrollTo(tester, _row('sp-04'));
    expect(_in('sp-04', 'Loyer'), findsOneWidget);
    expect(_in('sp-04', 'Prélèvement · chaque mois'), findsOneWidget);
    expect(_in('sp-04', _rent), findsOneWidget);
  });

  testWidgets('frequencies are phrased in French: every 2 months, month, '
      'subscription type', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    await _scrollTo(tester, _row('sp-06'));
    expect(_in('sp-06', 'Prélèvement · tous les 2 mois'), findsOneWidget);
    await _scrollTo(tester, _row('sp-07'));
    expect(_in('sp-07', 'Abonnement · chaque mois'), findsOneWidget);
  });

  testWidgets('selecting Compte joint lists Panier bio (chaque semaine) '
      'then Assurance habitation (chaque année) and hides the current '
      "account's payments", (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    await tester.tap(find.text('Compte joint'));
    await tester.pumpAndSettle();

    final title = find.text('Programmés · Compte joint');
    await _scrollTo(tester, title);
    expect(title, findsOneWidget);
    expect(find.text('Programmés · Compte courant'), findsNothing);
    expect(_in('sp-10', 'Prélèvement · chaque semaine'), findsOneWidget);
    expect(_in('sp-10', '3'), findsOneWidget);
    expect(_in('sp-10', 'déc.'), findsOneWidget);
    expect(_in('sp-11', 'Prélèvement · chaque année'), findsOneWidget);
    expect(_in('sp-11', '10'), findsOneWidget);
    expect(_row('sp-01'), findsNothing);
  });

  testWidgets('Livret A: Épargne auto is a "Revenu · toutes les 2 semaines" '
      'of +25,00 € on 4 déc.', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    await tester.tap(find.text('Livret A'));
    await tester.pumpAndSettle();

    await _scrollTo(tester, _row('sp-12'));
    expect(find.text('Programmés · Livret A'), findsOneWidget);
    expect(_in('sp-12', 'Revenu · toutes les 2 semaines'), findsOneWidget);
    expect(_in('sp-12', _savingsIncome), findsOneWidget);
    expect(_in('sp-12', '4'), findsOneWidget);
  });

  testWidgets('"+ Ajouter un paiement programmé" opens Ajout with Répétition '
      '"Chaque mois" and the selected account (Compte joint)', (tester) async {
    await pumpApp(tester);
    await _openAccounts(tester);
    await tester.tap(find.text('Compte joint'));
    await tester.pumpAndSettle();

    final add = find.text('+ Ajouter un paiement programmé');
    await _scrollTo(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsOneWidget);
    expect(find.textContaining('Chaque mois'), findsOneWidget);
    expect(find.text('Compte joint'), findsOneWidget);
  });

  testWidgets('swiping Salaire asks "Supprimer ce paiement programmé ?"; '
      'cancelling keeps it', (tester) async {
    final db = await pumpApp(tester);
    await _openAccounts(tester);
    await _scrollTo(tester, _row('sp-02'));

    await tester.drag(_row('sp-02'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    expect(find.text('Supprimer ce paiement programmé ?'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(_row('sp-02'), findsOneWidget);
    final all = (await tester.runAsync(
      () => DriftScheduledPaymentRepository(db).watchAll().first,
    ))!;
    expect(all.map((p) => p.id), contains('sp-02'));
  });

  testWidgets('confirming the deletion removes Salaire from the list and '
      'the database but keeps the transaction it already created', (
    tester,
  ) async {
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(
      () => DriftTransactionRepository(db).add(
        Transaction(
          id: 'tx-from-sp-02',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 11, 1),
          amount: const Money(265000),
          categoryId: 'cat-salary',
          label: 'Salaire',
          source: TransactionSource.manual,
          scheduledPaymentId: 'sp-02',
        ),
      ),
    );
    await pumpApp(tester, database: db);
    await _openAccounts(tester);
    await _scrollTo(tester, _row('sp-02'));

    await tester.drag(_row('sp-02'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(_row('sp-02'), findsNothing);
    expect(_row('sp-01'), findsOneWidget);
    final all = (await tester.runAsync(
      () => DriftScheduledPaymentRepository(db).watchAll().first,
    ))!;
    expect(all.map((p) => p.id), isNot(contains('sp-02')));
    expect(all, hasLength(11));
    final kept = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.where((t) => t.id == 'tx-from-sp-02');
    expect(kept, hasLength(1));
    expect(kept.single.amount, 265000);
  });

  testWidgets('at launch on 3 Dec, the due Panier bio of the joint account '
      'is already materialized (-32 €, sp-10, 3 Dec)', (tester) async {
    final db = await pumpApp(tester, now: DateTime(2026, 12, 3, 10));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pumpAndSettle();

    final rows = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.where((t) => t.scheduledPaymentId == 'sp-10').toList();
    expect(rows, hasLength(1));
    expect(rows.single.date, DateTime(2026, 12, 3));
    expect(rows.single.amount, -3200);
    expect(rows.single.accountId, DemoData.jointAccountId);
    expect(rows.single.source, 'manual');
  });
}
