import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/joint_fixtures.dart';
import '../../../helpers/pump_app.dart';

const _who = Key('add.who');
const _whoMe = Key('add.who.me');
const _whoOther = Key('add.who.other');

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

/// The app on the demo, with Hugo (« Moi ») and Léa on the joint account
/// unless [people] is false; [prepare] runs before the app starts.
Future<AppDatabase> _pump(
  WidgetTester tester, {
  bool people = true,
  Future<void> Function(AppDatabase db)? prepare,
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  await tester.runAsync(() async {
    if (people) await setJointPeople(db);
    await prepare?.call(db);
  });
  await pumpApp(tester, database: db);
  await _settle(tester);
  return db;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openAdd(WidgetTester tester) =>
    _tap(tester, find.byTooltip('Ajouter une opération'));

Future<void> _pickAccount(WidgetTester tester, String row, String name) async {
  await _tap(tester, find.text(row));
  await _tap(
    tester,
    find.descendant(of: find.byType(BottomSheet), matching: find.text(name)),
  );
}

Future<void> _enterAmount(WidgetTester tester, String amount) async {
  await tester.enterText(find.byKey(const Key('add.amount')), amount);
  await tester.pumpAndSettle();
}

Future<void> _save(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('add.save')));
  await _settle(tester);
}

Future<void> _openOperations(WidgetTester tester) async {
  await _tap(tester, find.byKey(const Key('home.operations.all')));
  await _settle(tester);
}

Finder _row(String id) => find.byKey(Key('operations.row.$id'));

Finder _inRow(String id, Finder matching) =>
    find.descendant(of: _row(id), matching: matching);

Future<void> _openRow(WidgetTester tester, String id) async {
  await _tap(tester, _row(id));
  await _settle(tester);
}

Finder _inKey(Key key, String text) => find.descendant(
  of: find.byKey(key),
  matching: find.text(text),
  matchRoot: true,
);

/// Whether the choice [key] is announced as the selected one.
bool _isSelected(Key key) => find
    .descendant(
      of: find.byKey(key),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Semantics &&
            (w.properties.selected == true || w.properties.checked == true),
      ),
      matchRoot: true,
    )
    .evaluate()
    .isNotEmpty;

Future<TransactionRow> _dbRow(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async => (await tester.runAsync(
  () => (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle(),
))!;

/// The transactions added since [before].
Future<List<TransactionRow>> _added(
  WidgetTester tester,
  AppDatabase db,
  Set<String> before,
) async =>
    (await tester.runAsync(() => db.select(db.transactions).get()))!
        .where((t) => !before.contains(t.id))
        .toList();

Future<Set<String>> _ids(WidgetTester tester, AppDatabase db) async =>
    (await _added(tester, db, const {})).map((t) => t.id).toSet();

void main() {
  testWidgets('Fait par is absent on a current account and offered on the '
      'joint one with « Moi » preselected', (tester) async {
    final db = await _pump(tester);
    final before = await _ids(tester, db);
    await _openAdd(tester);
    expect(find.byKey(_who), findsNothing);

    await _pickAccount(tester, 'Compte', 'Compte joint');

    expect(find.byKey(_who), findsOneWidget);
    expect(_inKey(_whoMe, 'Hugo'), findsOneWidget);
    expect(_inKey(_whoOther, 'Léa'), findsOneWidget);
    expect(_isSelected(_whoMe), isTrue);
    expect(_isSelected(_whoOther), isFalse);
    expect(find.text('à préciser'), findsNothing);

    await _enterAmount(tester, '12,50');
    await _save(tester);

    final added = await _added(tester, db, before);
    expect(added.single.personId, 'person-hugo');
  });

  testWidgets('a joint account whose persons have no name offers « Moi » and '
      "« L'autre », and records the person", (tester) async {
    final db = await _pump(tester, people: false);
    final before = await _ids(tester, db);
    await _openAdd(tester);
    await _pickAccount(tester, 'Compte', 'Compte joint');

    expect(_inKey(_whoMe, 'Moi'), findsOneWidget);
    expect(_inKey(_whoOther, "L'autre"), findsOneWidget);
    await _enterAmount(tester, '12,50');
    await _tap(tester, find.byKey(_whoOther));
    await _save(tester);

    final added = (await _added(tester, db, before)).single;
    final joint = (await tester.runAsync(
      () => DriftAccountRepository(db).getById(DemoData.jointAccountId),
    ))!;
    expect(added.personId, isNotNull);
    expect(added.personId, isNot(joint.myPersonId));
    expect(joint.people.map((p) => p.id), contains(added.personId));
    expect(doneBy("L'autre"), findsOneWidget);
    expect(
      find.descendant(of: doneBy("L'autre"), matching: find.text('L')),
      findsOneWidget,
    );
  });

  testWidgets('an expense made by Léa shows her initial on the Home and in '
      'Opérations, and reopens with her selected', (tester) async {
    final db = await _pump(tester);
    final before = await _ids(tester, db);
    await _openAdd(tester);
    await _pickAccount(tester, 'Compte', 'Compte joint');
    await _enterAmount(tester, '12,50');
    await _tap(tester, find.byKey(_whoOther));
    expect(_isSelected(_whoOther), isTrue);
    await _save(tester);

    final added = (await _added(tester, db, before)).single;
    expect(added.personId, 'person-lea');
    expect(doneBy('Léa'), findsOneWidget);
    expect(
      find.descendant(of: doneBy('Léa'), matching: find.text('L')),
      findsOneWidget,
    );

    await _openOperations(tester);
    expect(_inRow(added.id, doneBy('Léa')), findsOneWidget);
    expect(_inRow('tx-10', anyDoneBy), findsNothing);

    await _openRow(tester, added.id);
    expect(_isSelected(_whoOther), isTrue);
    expect(_isSelected(_whoMe), isFalse);
    await _save(tester);
    expect((await _dbRow(tester, db, added.id)).personId, 'person-lea');
  });

  testWidgets('a transfer to the joint account offers Fait par and records '
      'it on both movements; a transfer to Livret A does not', (tester) async {
    final db = await _pump(tester);
    final before = await _ids(tester, db);
    await _openAdd(tester);
    await _tap(tester, find.text('Virement'));

    await _pickAccount(tester, 'Vers', 'Livret A');
    expect(find.byKey(_who), findsNothing);
    await _pickAccount(tester, 'Vers', 'Compte joint');
    expect(find.byKey(_who), findsOneWidget);

    await _enterAmount(tester, '300');
    await _tap(tester, find.byKey(_whoOther));
    await _save(tester);

    final added = await _added(tester, db, before);
    expect(added.map((t) => t.personId), ['person-lea', 'person-lea']);
    await _openOperations(tester);
    // The row of a transfer is keyed by its debit movement.
    final debit = added.singleWhere((t) => t.amount < 0);
    expect(_inRow(debit.id, doneBy('Léa')), findsOneWidget);
  });

  testWidgets('a bank operation reads « à préciser » without badge, and '
      'saving it untouched guesses nobody', (tester) async {
    final db = await _pump(tester);
    await _openOperations(tester);
    expect(_row('tx-14'), findsOneWidget);
    expect(_inRow('tx-14', anyDoneBy), findsNothing);

    await _openRow(tester, 'tx-14');
    expect(find.byKey(_who), findsOneWidget);
    expect(find.text('à préciser'), findsOneWidget);
    expect(_isSelected(_whoMe), isFalse);
    expect(_isSelected(_whoOther), isFalse);
    await _save(tester);

    expect((await _dbRow(tester, db, 'tx-14')).personId, isNull);
  });

  testWidgets('choosing a person on a bank operation asks nothing', (
    tester,
  ) async {
    final db = await _pump(tester);
    await _openOperations(tester);
    await _openRow(tester, 'tx-14');

    await _tap(tester, find.byKey(_whoOther));
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('à préciser'), findsNothing);
    await _save(tester);

    final row = await _dbRow(tester, db, 'tx-14');
    expect(row.personId, 'person-lea');
    expect(row.amount, -1280);
    expect(row.source, 'bank');
    expect(_inRow('tx-14', doneBy('Léa')), findsOneWidget);
  });

  testWidgets('renaming a person changes the name and the initial in the '
      'lists', (tester) async {
    await _pump(tester, prepare: (db) => setPersonOf(db, 'tx-20', lea.id));
    await _tap(tester, find.byTooltip('Comptes'));
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('account.edit.acc-joint')));
    await tester.enterText(
      find.byKey(const Key('account.person.other')),
      'Zoé',
    );
    await _tap(tester, find.text('Enregistrer'));
    await _settle(tester);
    await _tap(tester, find.byTooltip('Accueil'));
    await _settle(tester);
    await _openOperations(tester);

    expect(doneBy('Léa'), findsNothing);
    expect(_inRow('tx-20', doneBy('Zoé')), findsOneWidget);
    expect(
      find.descendant(of: doneBy('Zoé'), matching: find.text('Z')),
      findsOneWidget,
    );
  });

  testWidgets('with the mode off, neither badge nor Fait par; the person is '
      'still stored', (tester) async {
    final db = await _pump(
      tester,
      prepare: (db) => setPersonOf(db, 'tx-20', lea.id),
    );
    await _openOperations(tester);
    expect(_inRow('tx-20', doneBy('Léa')), findsOneWidget);
    await _tap(tester, find.byTooltip('Retour'));
    await _settle(tester);
    await _tap(tester, find.byTooltip('Comptes'));
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('account.edit.acc-joint')));
    await _tap(tester, find.byKey(const Key('account.joint')));
    await _tap(tester, find.text('Enregistrer'));
    await _settle(tester);
    await _tap(tester, find.byTooltip('Accueil'));
    await _settle(tester);
    await _openOperations(tester);

    expect(anyDoneBy, findsNothing);
    await _openRow(tester, 'tx-20');
    expect(find.byKey(_who), findsNothing);
    await _save(tester);
    expect((await _dbRow(tester, db, 'tx-20')).personId, 'person-lea');
  });

  testWidgets('a future expense made by Léa is programmed with her', (
    tester,
  ) async {
    final db = await _pump(tester);
    await _openAdd(tester);
    await _pickAccount(tester, 'Compte', 'Compte joint');
    await _tap(tester, find.byKey(const Key('add.date')));
    await _tap(tester, find.text('30'));
    await _tap(tester, find.text('OK'));
    await _enterAmount(tester, '40');
    await _tap(tester, find.byKey(_whoOther));
    await _save(tester);

    final payments = (await tester.runAsync(
      () => DriftScheduledPaymentRepository(db).getAll(),
    ))!;
    final programmed = payments.singleWhere((p) => p.amount.cents == -4000);
    expect(programmed.personId, 'person-lea');
  });

  testWidgets('editing a scheduled payment made by Léa shows her and keeps '
      'her', (tester) async {
    final db = await _pump(
      tester,
      prepare: (db) async {
        final repository = DriftScheduledPaymentRepository(db);
        final basket = (await repository.getAll()).firstWhere(
          (p) => p.id == 'sp-10',
        );
        await repository.upsert(
          ScheduledPayment(
            id: basket.id,
            accountId: basket.accountId,
            amount: basket.amount,
            categoryId: basket.categoryId,
            label: basket.label,
            kind: basket.kind,
            recurrence: basket.recurrence,
            personId: lea.id,
          ),
        );
      },
    );
    await _tap(tester, find.byTooltip('Comptes'));
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('scheduled.all')));
    await _settle(tester);
    await _tap(tester, find.byKey(const Key('scheduledList.row.sp-10')));
    await _settle(tester);
    expect(_isSelected(_whoOther), isTrue);
    await _save(tester);

    final payments = (await tester.runAsync(
      () => DriftScheduledPaymentRepository(db).getAll(),
    ))!;
    expect(payments.firstWhere((p) => p.id == 'sp-10').personId, 'person-lea');
  });
}
