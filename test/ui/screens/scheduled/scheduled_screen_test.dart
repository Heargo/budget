import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:budget/ui/screens/add/add_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Finder _row(String id) => find.byKey(Key('scheduledList.row.$id'));

Finder _switch(String id) => find.byKey(Key('scheduledList.row.$id.switch'));

Finder _in(String id, String text) =>
    find.descendant(of: _row(id), matching: find.text(text));

double _y(WidgetTester tester, Finder f) => tester.getTopLeft(f).dy;

Future<AppDatabase> _openList(
  WidgetTester tester, {
  Future<void> Function(DriftScheduledPaymentRepository repo)? prepare,
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  if (prepare != null) {
    await tester.runAsync(() => prepare(DriftScheduledPaymentRepository(db)));
  }
  await pumpApp(tester, database: db);
  await _settle(tester);
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
  final all = find.byKey(const Key('scheduled.all'));
  await tester.ensureVisible(all);
  await tester.pumpAndSettle();
  await tester.tap(all);
  await tester.pumpAndSettle();
  return db;
}

Future<ScheduledPayment> _stored(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async =>
    (await tester.runAsync(() => DriftScheduledPaymentRepository(db).getAll()))!
        .firstWhere((p) => p.id == id);

void main() {
  testWidgets('Comptes > Tout voir opens the list: Assurance auto, Salaire, '
      'Virement → Joint sorted by next due date, with their account', (
    tester,
  ) async {
    await _openList(tester);

    expect(_row('sp-01'), findsOneWidget);
    expect(_row('sp-02'), findsOneWidget);
    expect(_row('sp-03'), findsOneWidget);
    expect(_y(tester, _row('sp-01')), lessThan(_y(tester, _row('sp-02'))));
    expect(_y(tester, _row('sp-02')), lessThan(_y(tester, _row('sp-03'))));
    expect(_in('sp-01', 'Assurance auto'), findsOneWidget);
    expect(_in('sp-01', 'Prélèvement · chaque trimestre'), findsOneWidget);
    expect(_in('sp-01', 'Compte courant'), findsOneWidget);
    expect(_in('sp-01', '−54,20 €'), findsOneWidget);
    expect(_in('sp-01', '30'), findsOneWidget);
    expect(_in('sp-01', 'nov.'), findsOneWidget);
    expect(_in('sp-02', '+2 650,00 €'), findsOneWidget);
    expect(_in('sp-03', 'Virement → Joint'), findsOneWidget);
    expect(_in('sp-03', 'Virement programmé · chaque mois'), findsOneWidget);
    expect(find.text('Actifs'), findsOneWidget);
    expect(find.text('En pause'), findsNothing);
  });

  testWidgets('the account pills filter the list: Compte joint keeps Panier '
      'bio and Assurance habitation only', (tester) async {
    await _openList(tester);
    expect(_row('sp-01'), findsOneWidget);

    await tester.tap(find.byKey(const Key('scheduledList.account.acc-joint')));
    await tester.pumpAndSettle();

    expect(_row('sp-10'), findsOneWidget);
    expect(_row('sp-11'), findsOneWidget);
    expect(_row('sp-01'), findsNothing);
    expect(_row('sp-12'), findsNothing);
  });

  testWidgets('every active row has a switch that is on', (tester) async {
    await _openList(tester);

    expect(_switch('sp-01'), findsOneWidget);
    expect(tester.widget<Switch>(_switch('sp-01')).value, isTrue);
  });

  testWidgets('pausing Assurance auto moves it under "En pause" in the DB '
      'and the list', (tester) async {
    final db = await _openList(tester);

    await tester.tap(_switch('sp-01'));
    await _settle(tester);

    expect(find.text('En pause'), findsOneWidget);
    expect(_row('sp-01'), findsOneWidget);
    expect(
      _y(tester, find.text('En pause')),
      lessThan(_y(tester, _row('sp-01'))),
    );
    expect(
      _y(tester, _row('sp-02')),
      lessThan(_y(tester, find.text('En pause'))),
    );
    expect(tester.widget<Switch>(_switch('sp-01')).value, isFalse);
    expect((await _stored(tester, db, 'sp-01')).active, isFalse);
  });

  testWidgets('a paused Assurance auto disappears from Comptes and from À '
      'venir ce mois on the home screen', (tester) async {
    await _openList(tester);
    await tester.tap(_switch('sp-01'));
    await _settle(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('scheduled.sp-01')), findsNothing);
    expect(find.byKey(const Key('scheduled.sp-02')), findsOneWidget);

    await tester.tap(find.byTooltip('Retour'));
    await _settle(tester);
    expect(find.text('Assurance auto'), findsNothing);
    expect(find.text('À venir ce mois'), findsNothing);
  });

  testWidgets('reactivating a paused payment puts it back under Actifs and '
      'sets materializedThrough to the eve (26 Nov)', (tester) async {
    final db = await _openList(
      tester,
      prepare: (repo) async {
        final all = await repo.getAll();
        await repo.upsert(
          all.firstWhere((p) => p.id == 'sp-01').copyWith(active: false),
        );
      },
    );
    expect(find.text('En pause'), findsOneWidget);
    expect(tester.widget<Switch>(_switch('sp-01')).value, isFalse);

    await tester.tap(_switch('sp-01'));
    await _settle(tester);

    expect(find.text('En pause'), findsNothing);
    expect(tester.widget<Switch>(_switch('sp-01')).value, isTrue);
    final p = await _stored(tester, db, 'sp-01');
    expect(p.active, isTrue);
    expect(p.materializedThrough, DateTime(2026, 11, 26));
  });

  testWidgets('a finished payment sits under "Terminés", folded behind '
      'scheduledList.ended, without a switch', (tester) async {
    await _openList(
      tester,
      prepare: (repo) => repo.upsert(
        ScheduledPayment(
          id: 'sp-done',
          accountId: 'acc-current',
          amount: const Money(-1000),
          label: 'Cadeau',
          kind: ScheduledPaymentKind.bill,
          recurrence: RecurrencePreset.once.toRecurrence(
            start: DateTime(2026, 11, 10),
          ),
          materializedThrough: DateTime(2026, 11, 10),
        ),
      ),
    );

    expect(find.text('Terminés'), findsOneWidget);
    expect(_row('sp-done'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('scheduledList.ended')));
    await tester.tap(find.byKey(const Key('scheduledList.ended')));
    await tester.pumpAndSettle();

    expect(_row('sp-done'), findsOneWidget);
    expect(_in('sp-done', 'Cadeau'), findsOneWidget);
    expect(_switch('sp-done'), findsNothing);
  });

  testWidgets('touching Loyer opens "Modifier le paiement programmé", '
      'prefilled', (tester) async {
    await _openList(tester);

    await tester.tap(_row('sp-04'));
    await tester.pumpAndSettle();

    expect(find.byType(AddScreen), findsOneWidget);
    expect(find.text('Modifier le paiement programmé'), findsOneWidget);
    expect(find.text('Nouvelle opération'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(AddScreen),
        matching: find.text('−890,00 €'),
      ),
      findsOneWidget,
    );
    expect(find.text('Supprimer'), findsOneWidget);
  });

  testWidgets('Loyer 890 -> 910: the list shows -910,00 EUR and the rent '
      'already recorded stays at 890', (tester) async {
    final db = await _openList(tester, prepare: (_) async {});
    await tester.runAsync(
      () => DriftTransactionRepository(db).add(
        Transaction(
          id: 'tx-rent-nov',
          accountId: 'acc-current',
          date: DateTime(2026, 11, 2),
          amount: const Money(-89000),
          categoryId: 'cat-housing',
          label: 'Loyer',
          source: TransactionSource.manual,
          scheduledPaymentId: 'sp-04',
        ),
      ),
    );
    await tester.tap(_row('sp-04'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('add.amount')), '910,00');
    await tester.pump();
    await tester.tap(find.byKey(const Key('add.save')));
    await _settle(tester);

    expect(find.text('Modifier le paiement programmé'), findsNothing);
    expect(_in('sp-04', '−910,00 €'), findsOneWidget);
    expect((await _stored(tester, db, 'sp-04')).amount, const Money(-91000));
    final past = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.singleWhere((t) => t.id == 'tx-rent-nov');
    expect(past.amount, -89000);
  });

  testWidgets('Supprimer asks for confirmation; Annuler keeps the payment, '
      'confirming deletes it and keeps the transactions it created', (
    tester,
  ) async {
    final db = await _openList(tester);
    await tester.runAsync(
      () => DriftTransactionRepository(db).add(
        Transaction(
          id: 'tx-rent-nov',
          accountId: 'acc-current',
          date: DateTime(2026, 11, 2),
          amount: const Money(-89000),
          categoryId: 'cat-housing',
          label: 'Loyer',
          source: TransactionSource.manual,
          scheduledPaymentId: 'sp-04',
        ),
      ),
    );
    await tester.tap(_row('sp-04'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer ce paiement programmé ?'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Modifier le paiement programmé'), findsOneWidget);

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Supprimer'),
      ),
    );
    await _settle(tester);

    expect(find.text('Modifier le paiement programmé'), findsNothing);
    expect(_row('sp-04'), findsNothing);
    expect(_row('sp-01'), findsOneWidget);
    final all = (await tester.runAsync(
      () => DriftScheduledPaymentRepository(db).getAll(),
    ))!;
    expect(all.map((p) => p.id), isNot(contains('sp-04')));
    final kept = (await tester.runAsync(
      () => db.select(db.transactions).get(),
    ))!.where((t) => t.id == 'tx-rent-nov');
    expect(kept, hasLength(1));
  });
}
