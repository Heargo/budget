import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/screens/add/add_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

final _label = find.byKey(const Key('add.label'));
Finder _chip(String label) => find.byKey(Key('add.labelSuggestion.$label'));

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

var _seq = 0;

/// Manual Restaurants history: Cantine Monday to Thursday at about 9 EUR,
/// Pizza Nonna on Fridays at about 18 EUR.
Future<AppDatabase> _pumpWithHistory(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  final repo = DriftTransactionRepository(db);
  Future<void> add(String label, DateTime date, int cents) => repo.add(
    Transaction(
      id: 'hist-${_seq++}',
      accountId: DemoData.currentAccountId,
      date: date,
      amount: Money(cents),
      categoryId: 'cat-restaurants',
      label: label,
      source: TransactionSource.manual,
    ),
  );
  await tester.runAsync(() async {
    for (final day in [2, 3, 4, 5, 9]) {
      await add('Cantine', DateTime(2026, 11, day), -900);
    }
    for (final day in [6, 13, 20]) {
      await add('Pizza Nonna', DateTime(2026, 11, day), -1800);
    }
  });
  await pumpApp(tester, database: db, locale: locale);
  await _settle(tester);
  return db;
}

Future<void> _openAdd(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter une opération'));
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

Future<void> _enterAmount(WidgetTester tester, String amount) async {
  await tester.enterText(find.byKey(const Key('add.amount')), amount);
  await tester.pump();
  await _settle(tester);
}

Future<void> _enterLabel(WidgetTester tester, String text) async {
  await tester.enterText(_label, text);
  await tester.pump();
  await _settle(tester);
}

String _labelText(WidgetTester tester) =>
    tester.widget<TextField>(_label).controller?.text ?? '';

Future<void> _save(WidgetTester tester, {String button = 'Enregistrer'}) async {
  await tester.tap(find.text(button));
  await tester.pumpAndSettle();
  await _settle(tester);
}

Future<List<TransactionRow>> _transactions(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(() => db.select(db.transactions).get()))!;

Future<List<ScheduledPayment>> _payments(
  WidgetTester tester,
  AppDatabase db,
) async => (await tester.runAsync(
  () => DriftScheduledPaymentRepository(db).getAll(),
))!;

Future<TransactionRow> _added(
  WidgetTester tester,
  AppDatabase db,
  Set<String> before,
) async {
  final added = (await _transactions(
    tester,
    db,
  )).where((t) => !before.contains(t.id)).toList();
  expect(added, hasLength(1));
  return added.single;
}

Future<Set<String>> _ids(WidgetTester tester, AppDatabase db) async =>
    (await _transactions(tester, db)).map((t) => t.id).toSet();

Future<void> _pickDay(WidgetTester tester, String day, {int months = 0}) async {
  await tester.tap(find.byKey(const Key('add.date')));
  await tester.pumpAndSettle();
  for (var i = 0; i < months; i++) {
    await tester.tap(find.byTooltip('Mois suivant'));
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text(day));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

double _x(WidgetTester tester, Finder f) => tester.getTopLeft(f).dx;

void main() {
  group('the field', () {
    testWidgets('sits on the Add screen with the category as placeholder and '
        'hint', (tester) async {
      await pumpApp(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Restaurants');

      expect(find.text('Libellé'), findsOneWidget);
      expect(_label, findsOneWidget);
      expect(
        find.descendant(of: _label, matching: find.text('Restaurants')),
        findsOneWidget,
      );
      // The demo's Restaurants operations carry labels: the hint lists the
      // suggestions instead of the empty-label default.
      expect(
        find.text('suggestions : catégorie, montant, date'),
        findsOneWidget,
      );
      expect(find.byTooltip('Effacer le libellé'), findsNothing);
      final field = tester.widget<TextField>(_label);
      expect(field.maxLength, 60);
    });

    testWidgets('a transfer shows Virement as placeholder', (tester) async {
      await pumpApp(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Virement');

      expect(
        find.descendant(of: _label, matching: find.text('Virement')),
        findsOneWidget,
      );
    });

    testWidgets('typing shows the clear button, which empties the field', (
      tester,
    ) async {
      await pumpApp(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Restaurants');

      await _enterLabel(tester, 'Pizza');
      expect(find.byTooltip('Effacer le libellé'), findsOneWidget);
      await tester.tap(find.byTooltip('Effacer le libellé'));
      await tester.pumpAndSettle();

      expect(_labelText(tester), '');
      expect(find.byTooltip('Effacer le libellé'), findsNothing);
    });

    testWidgets('the amount keeps the focus when the screen opens', (
      tester,
    ) async {
      await pumpApp(tester);
      await _openAdd(tester);

      final amount = tester.widget<TextField>(
        find.byKey(const Key('add.amount')),
      );
      expect(amount.focusNode?.hasFocus, isTrue);
      expect(
        tester.widget<TextField>(_label).focusNode?.hasFocus ?? false,
        isFalse,
      );
    });

    testWidgets('English: Label, Clear label', (tester) async {
      await pumpApp(tester, locale: const Locale('en'));
      await tester.tap(find.byTooltip('Add a transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restaurants'));
      await tester.pumpAndSettle();
      await tester.enterText(_label, 'Pizza');
      await tester.pump();

      expect(find.text('Label'), findsOneWidget);
      expect(find.byTooltip('Clear label'), findsOneWidget);
    });
  });

  group('saving', () {
    testWidgets('12,50 in Restaurants labelled Pizza Nonna: stored, shown on '
        'Home and found by the search', (tester) async {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = await pumpApp(tester);
      final before = await _ids(tester, db);
      await _openAdd(tester);

      await _enterAmount(tester, '12,50');
      await _tapText(tester, 'Restaurants');
      await _enterLabel(tester, 'Pizza Nonna');
      await _save(tester);

      final row = await _added(tester, db, before);
      expect(row.label, 'Pizza Nonna');
      expect(row.amount, -1250);
      expect(row.categoryId, 'cat-restaurants');
      expect(find.text('Pizza Nonna'), findsOneWidget);

      await tester.tap(find.byKey(const Key('home.operations.all')));
      await _settle(tester);
      await tester.enterText(
        find.byKey(const Key('operations.search')),
        'pizza',
      );
      await tester.pumpAndSettle();
      expect(find.text('Pizza Nonna'), findsOneWidget);
    });

    testWidgets('an empty field keeps the category name', (tester) async {
      final db = await pumpApp(tester);
      final before = await _ids(tester, db);
      await _openAdd(tester);

      await _enterAmount(tester, '12,50');
      await _tapText(tester, 'Restaurants');
      expect(_label, findsOneWidget);
      await _save(tester);

      expect((await _added(tester, db, before)).label, 'Restaurants');
    });

    testWidgets('blanks only count as empty', (tester) async {
      final db = await pumpApp(tester);
      final before = await _ids(tester, db);
      await _openAdd(tester);

      await _enterAmount(tester, '12,50');
      await _tapText(tester, 'Restaurants');
      await _enterLabel(tester, '   ');
      await _save(tester);

      expect((await _added(tester, db, before)).label, 'Restaurants');
    });

    testWidgets('spaces are trimmed and collapsed', (tester) async {
      final db = await pumpApp(tester);
      final before = await _ids(tester, db);
      await _openAdd(tester);

      await _enterAmount(tester, '12,50');
      await _tapText(tester, 'Restaurants');
      await _enterLabel(tester, '  Pizza  Nonna   ');
      await _save(tester);

      expect((await _added(tester, db, before)).label, 'Pizza Nonna');
    });

    testWidgets('61 characters do not go through: 60 at most', (tester) async {
      final db = await pumpApp(tester);
      final before = await _ids(tester, db);
      await _openAdd(tester);

      await _enterAmount(tester, '12,50');
      await _tapText(tester, 'Restaurants');
      await _enterLabel(tester, 'a' * 61);
      expect(_labelText(tester).length, lessThanOrEqualTo(60));
      await _save(tester);

      expect((await _added(tester, db, before)).label, 'a' * 60);
    });

    testWidgets('a transfer labelled Épargne vacances: both legs carry it', (
      tester,
    ) async {
      final db = await pumpApp(tester);
      final before = await _ids(tester, db);
      await _openAdd(tester);

      await _tapText(tester, 'Virement');
      await _enterAmount(tester, '300');
      await _enterLabel(tester, 'Épargne vacances');
      await _save(tester);

      final added = (await _transactions(
        tester,
        db,
      )).where((t) => !before.contains(t.id)).toList();
      expect(added, hasLength(2));
      expect(added.map((t) => t.label), [
        'Épargne vacances',
        'Épargne vacances',
      ]);
    });

    testWidgets('an empty field on a transfer keeps Virement', (tester) async {
      final db = await pumpApp(tester);
      final before = await _ids(tester, db);
      await _openAdd(tester);

      await _tapText(tester, 'Virement');
      await _enterAmount(tester, '300');
      expect(_label, findsOneWidget);
      await _save(tester);

      final added = (await _transactions(
        tester,
        db,
      )).where((t) => !before.contains(t.id)).toList();
      expect(added.map((t) => t.label), ['Virement', 'Virement']);
    });

    testWidgets('a future entry labelled Netflix: the scheduled payment '
        'carries it', (tester) async {
      final db = await pumpApp(tester);
      final before = (await _payments(tester, db)).map((p) => p.id).toSet();
      await _openAdd(tester);

      await _pickDay(tester, '15', months: 1);
      await _enterAmount(tester, '13,49');
      await _tapText(tester, 'Abonnements');
      await _enterLabel(tester, 'Netflix');
      await _save(tester, button: 'Programmer');

      final added = (await _payments(
        tester,
        db,
      )).where((p) => !before.contains(p.id)).single;
      expect(added.label, 'Netflix');
    });

    testWidgets('a repeated entry labelled Netflix: the payment and today\'s '
        'operation carry it', (tester) async {
      final db = await pumpApp(tester);
      final before = (await _payments(tester, db)).map((p) => p.id).toSet();
      final beforeTx = await _ids(tester, db);
      await _openAdd(tester);

      await _enterAmount(tester, '13,49');
      await _tapText(tester, 'Abonnements');
      await _enterLabel(tester, 'Netflix');
      await _tapText(tester, 'Répétition');
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Chaque mois'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Valider'),
        ),
      );
      await tester.pumpAndSettle();
      await _save(tester);

      final payment = (await _payments(
        tester,
        db,
      )).where((p) => !before.contains(p.id)).single;
      expect(payment.label, 'Netflix');
      expect((await _added(tester, db, beforeTx)).label, 'Netflix');
    });
  });

  group('suggestions', () {
    testWidgets('Restaurants shows the chips with the hint, none without '
        'history', (tester) async {
      await _pumpWithHistory(tester);
      await _openAdd(tester);
      expect(_chip('Pizza Nonna'), findsNothing);

      await _tapText(tester, 'Restaurants');
      await _settle(tester);

      expect(_chip('Cantine'), findsOneWidget);
      expect(_chip('Pizza Nonna'), findsOneWidget);
      // The raw bank label of the DemoData Restaurants rows is not offered.
      expect(_chip('Restaurant'), findsNothing);
      expect(
        find.text('suggestions : catégorie, montant, date'),
        findsOneWidget,
      );

      await _tapText(tester, 'Courses');
      await _settle(tester);
      expect(_chip('Cantine'), findsNothing);
      expect(_chip('Pizza Nonna'), findsNothing);
    });

    testWidgets('touching a chip fills the field and selects the chip', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpWithHistory(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Restaurants');
      await _settle(tester);
      expect(
        tester.getSemantics(_chip('Pizza Nonna')),
        isNot(isSemantics(isSelected: true)),
      );

      await tester.tap(_chip('Pizza Nonna'));
      await tester.pumpAndSettle();

      expect(_labelText(tester), 'Pizza Nonna');
      expect(
        tester.getSemantics(_chip('Pizza Nonna')),
        isSemantics(isSelected: true),
      );
      expect(find.text('Nouvelle opération'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('changing the amount reorders the chips', (tester) async {
      await _pumpWithHistory(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Restaurants');

      await _enterAmount(tester, '9');
      expect(
        _x(tester, _chip('Cantine')),
        lessThan(_x(tester, _chip('Pizza Nonna'))),
      );

      await _enterAmount(tester, '18');
      expect(
        _x(tester, _chip('Pizza Nonna')),
        lessThan(_x(tester, _chip('Cantine'))),
      );
    });

    testWidgets('typing filters the chips: pi keeps Pizza Nonna, zzz none', (
      tester,
    ) async {
      await _pumpWithHistory(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Restaurants');

      await _enterLabel(tester, 'pi');
      expect(_chip('Pizza Nonna'), findsOneWidget);
      expect(_chip('Cantine'), findsNothing);

      await _enterLabel(tester, 'zzz');
      expect(_chip('Pizza Nonna'), findsNothing);
      expect(_chip('Cantine'), findsNothing);
    });

    testWidgets('a text equal to a suggestion keeps every chip', (
      tester,
    ) async {
      await _pumpWithHistory(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Restaurants');

      await _enterLabel(tester, 'cantine');

      expect(_chip('Cantine'), findsOneWidget);
      expect(_chip('Pizza Nonna'), findsOneWidget);
    });

    testWidgets('a transfer shows no chips', (tester) async {
      await _pumpWithHistory(tester);
      await _openAdd(tester);
      await _tapText(tester, 'Restaurants');
      await _settle(tester);
      expect(_chip('Cantine'), findsOneWidget);

      await _tapText(tester, 'Virement');
      await _settle(tester);

      expect(_chip('Cantine'), findsNothing);
      expect(_chip('Pizza Nonna'), findsNothing);
    });

    testWidgets('English: the chips row is labelled Suggested labels', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await _pumpWithHistory(tester, locale: const Locale('en'));
      await tester.tap(find.byTooltip('Add a transaction'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restaurants'));
      await _settle(tester);

      expect(find.bySemanticsLabel('Suggested labels'), findsOneWidget);
      semantics.dispose();
    });
  });

  group('editing', () {
    Future<AppDatabase> pumpHome(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = await pumpApp(tester);
      await _settle(tester);
      return db;
    }

    Future<void> openRow(WidgetTester tester, String id) async {
      await tester.tap(find.byKey(const Key('home.operations.all')));
      await _settle(tester);
      await tester.tap(find.byKey(Key('operations.row.$id')));
      await tester.pumpAndSettle();
    }

    Future<void> addManual(
      WidgetTester tester,
      AppDatabase db,
      String id,
      String label,
      String category,
    ) async {
      await tester.runAsync(
        () => DriftTransactionRepository(db).add(
          Transaction(
            id: id,
            accountId: DemoData.currentAccountId,
            date: DateTime(2026, 11, 26),
            amount: const Money(-1500),
            categoryId: category,
            label: label,
            source: TransactionSource.manual,
          ),
        ),
      );
      await _settle(tester);
    }

    Future<TransactionRow> row(
      WidgetTester tester,
      AppDatabase db,
      String id,
    ) async => (await tester.runAsync(
      () => (db.select(
        db.transactions,
      )..where((t) => t.id.equals(id))).getSingle(),
    ))!;

    testWidgets('a label equal to the category name leaves the field empty, '
        'and follows a category change', (tester) async {
      final db = await pumpHome(tester);
      await addManual(tester, db, 'tx-same', 'Courses', 'cat-groceries');
      await openRow(tester, 'tx-same');
      expect(find.text("Modifier l'opération"), findsOneWidget);
      expect(_labelText(tester), '');

      await _tapText(tester, 'Restaurants');
      await _save(tester);

      final stored = await row(tester, db, 'tx-same');
      expect(stored.categoryId, 'cat-restaurants');
      expect(stored.label, 'Restaurants');
    });

    testWidgets('a custom label prefills the field and survives a category '
        'change', (tester) async {
      final db = await pumpHome(tester);
      await addManual(
        tester,
        db,
        'tx-custom',
        'Marché du samedi',
        'cat-groceries',
      );
      await openRow(tester, 'tx-custom');
      expect(_labelText(tester), 'Marché du samedi');

      await _tapText(tester, 'Restaurants');
      await _save(tester);

      final stored = await row(tester, db, 'tx-custom');
      expect(stored.categoryId, 'cat-restaurants');
      expect(stored.label, 'Marché du samedi');
    });

    testWidgets('the edited entry is not suggested to itself', (tester) async {
      final db = await pumpHome(tester);
      await addManual(
        tester,
        db,
        'tx-self',
        'Marché du samedi',
        'cat-groceries',
      );
      await openRow(tester, 'tx-self');
      await _enterLabel(tester, '');

      expect(_chip('Marché du samedi'), findsNothing);
    });

    testWidgets('a matched entry: the label changes without unlocking, the '
        'amount stays the bank\'s', (tester) async {
      final db = await pumpHome(tester);
      await openRow(tester, 'tx-09');
      expect(find.text('Montant fixé par la banque'), findsWidgets);
      expect(_labelText(tester), 'Carrefour City');

      await _enterLabel(tester, 'Carrefour Express');
      await _save(tester);

      expect(find.text('Modifier quand même'), findsNothing);
      expect(find.byType(AddScreen), findsNothing);
      final stored = await row(tester, db, 'tx-09');
      expect(stored.label, 'Carrefour Express');
      expect(stored.amount, -2340);
      expect(stored.date, DateTime(2026, 11, 26));
    });

    testWidgets('a scheduled payment prefills its custom label and saves a '
        'new one', (tester) async {
      final db = await pumpHome(tester);
      await tester.tap(find.byTooltip('Comptes'));
      await tester.pumpAndSettle();
      final all = find.byKey(const Key('scheduled.all'));
      await tester.ensureVisible(all);
      await tester.pumpAndSettle();
      await tester.tap(all);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scheduledList.row.sp-04')));
      await tester.pumpAndSettle();
      expect(find.text('Modifier le paiement programmé'), findsOneWidget);
      expect(_labelText(tester), 'Loyer');

      await _enterLabel(tester, 'Loyer Paris');
      await tester.tap(find.byKey(const Key('add.save')));
      await _settle(tester);

      final stored = (await _payments(
        tester,
        db,
      )).firstWhere((p) => p.id == 'sp-04');
      expect(stored.label, 'Loyer Paris');
    });
  });
}
