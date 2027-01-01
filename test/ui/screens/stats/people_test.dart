import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/application/navigation.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/person.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/joint_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Contract of ticket stats/07: tab Key('stats.tab.people'), header button
// Key('stats.filter'), sheet rows Key('stats.filter.joint.<accountId>'),
// Key('stats.people.total'), Key('stats.people.row.<me|other|unset>'),
// Key('stats.people.assign.<transactionId>.<me|other>'),
// Key('stats.people.more'), Key('stats.people.month.<yyyy-MM>'),
// Key('stats.people.category.<categoryId>').
//
// The joint account of DemoData in November: Courses du mois 153,20 (6th),
// Restaurant 62,00 (14th), Courses drive 61,30 (17th), Cinéma 21,00 (23rd,
// matched with the bank), Pharmacie du Marché 12,80 (25th): 310,30 €.

const _joint = DemoData.jointAccountId;

void _size(
  WidgetTester tester, {
  double width = 800,
  double height = 3200,
  double scale = 1,
}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pumpAndSettle();
}

/// Lets the toast leave, or its timer fails the test.
Future<void> _expireToast(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  expect(finder, findsOneWidget, reason: key);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await _settle(tester);
}

Future<AppDatabase> _db(
  WidgetTester tester, [
  Future<void> Function(AppDatabase db)? prepare,
]) async => (await tester.runAsync(() async {
  final db = await demoDatabase();
  await prepare?.call(db);
  return db;
}))!;

/// Opens Statistics › Personnes on the app.
Future<void> _openPeople(WidgetTester tester, {bool en = false}) async {
  await tester.tap(find.byTooltip(en ? 'Statistics' : 'Statistiques'));
  await tester.pumpAndSettle();
  await _tap(tester, 'stats.tab.people');
}

String _plain(String s) =>
    s.replaceAll('\u00a0', ' ').replaceAll('\u202f', ' ');

/// The texts shown within the widget of [key].
List<String> _texts(WidgetTester tester, String key) => [
  for (final w in tester.widgetList<RichText>(
    find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(RichText),
      matchRoot: true,
    ),
  ))
    _plain(w.text.toPlainText()),
];

Finder _said(String text) => find.byWidgetPredicate(
  (w) => w is RichText && _plain(w.text.toPlainText()) == text,
  description: 'the text "$text"',
);

void _expectTotal(WidgetTester tester, String amount) =>
    expect(_texts(tester, 'stats.people.total'), contains(amount));

void _expectRow(
  WidgetTester tester,
  String who,
  String name,
  String percent,
  String amount,
) => expect(
  _texts(tester, 'stats.people.row.$who'),
  containsAll([name, percent, amount]),
  reason: who,
);

String _label(WidgetTester tester, String key) =>
    _plain(tester.getSemantics(find.byKey(Key(key))).label);

Future<String?> _personOf(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async => tester.runAsync<String?>(
  () async => (await DriftTransactionRepository(db).getById(id))!.personId,
);

Finder _assign(String id, [String who = 'other']) =>
    find.byKey(Key('stats.people.assign.$id.$who'));

Future<void> _setPersons(AppDatabase db) async {
  await setJointPeople(db);
  await setPersonOf(db, 'tx-11', hugo.id);
  await setPersonOf(db, 'tx-12', lea.id);
}

/// An expense of the joint account, outside DemoData.
Future<void> _spend(
  AppDatabase db,
  String id,
  DateTime date,
  int cents, {
  String account = _joint,
  String? person,
  String category = 'cat-groceries',
}) => DriftTransactionRepository(db).add(
  Transaction(
    id: id,
    accountId: account,
    date: date,
    amount: Money(-cents),
    categoryId: category,
    label: id,
    source: TransactionSource.manual,
    personId: person,
  ),
);

/// October: 30,00 € by Léa and 60,00 € of Loisirs to set.
Future<void> _october(AppDatabase db) async {
  await _setPersons(db);
  await _spend(db, 'oct-lea', DateTime(2026, 10, 8), 3000, person: lea.id);
  await _spend(
    db,
    'oct-none',
    DateTime(2026, 10, 12),
    6000,
    category: 'cat-leisure',
  );
}

Future<void> _setKind(AppDatabase db, AccountKind kind) async {
  final accounts = DriftAccountRepository(db);
  final a = (await accounts.getById(_joint))!;
  await accounts.update(
    Account(
      id: a.id,
      name: a.name,
      shortName: a.shortName,
      number: a.number,
      kind: kind,
      colorRef: a.colorRef,
      openingBalance: a.openingBalance,
      people: a.people,
      myPersonId: a.myPersonId,
    ),
  );
}

Future<void> _secondJoint(AppDatabase db) async {
  await _setPersons(db);
  await DriftAccountRepository(db).add(
    const Account(
      id: 'acc-joint2',
      name: 'Joint vacances',
      shortName: 'Vacances',
      number: '2222',
      kind: AccountKind.joint,
      colorRef: ColorRef.palette(3),
      openingBalance: Money(0),
    ),
  );
  await _spend(db, 'hotel', DateTime(2026, 11, 9), 4200, account: 'acc-joint2');
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

void main() {
  group('tab', () {
    testWidgets('sits between Catégories and Épargne', (tester) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, setJointPeople));
      await _openPeople(tester);

      double x(String name) =>
          tester.getCenter(find.byKey(Key('stats.tab.$name'))).dx;
      expect(x('people'), greaterThan(x('categories')));
      expect(x('people'), lessThan(x('savings')));
      expect(
        find.descendant(
          of: find.byKey(const Key('stats.tab.people')),
          matching: find.text('Personnes'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('absent without a joint account, and Évolution comes back '
        'when the mode is turned off on it', (tester) async {
      _size(tester);
      final db = await _db(tester, setJointPeople);
      await pumpApp(tester, database: db);
      await _openPeople(tester);

      await tester.runAsync(() => _setKind(db, AccountKind.current));
      await _settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('stats.tab.people')), findsNothing);
      expect(find.byKey(const Key('stats.people.total')), findsNothing);
      expect(_container(tester).read(statsTabProvider), StatsTab.evolution);

      await tester.runAsync(() => _setKind(db, AccountKind.joint));
      await _settle(tester);
      expect(find.byKey(const Key('stats.tab.people')), findsOneWidget);
    });
  });

  group('account shown', () {
    testWidgets('the joint one, leaving the filter of the home alone', (
      tester,
    ) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, _setPersons));
      const current = AccountFilter.account(DemoData.currentAccountId);
      _container(tester).read(accountFilterProvider.notifier).select(current);
      await _openPeople(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('stats.filter')),
          matching: find.text('Compte joint'),
        ),
        findsOneWidget,
      );
      _expectTotal(tester, '310,30 €');
      expect(_container(tester).read(accountFilterProvider), current);

      await _tap(tester, 'stats.tab.evolution');
      expect(_container(tester).read(accountFilterProvider), current);
      expect(
        find.descendant(
          of: find.byKey(const Key('stats.filter')),
          matching: find.text('Compte courant'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('with two joint accounts, the sheet lists only them and the '
        'choice changes the tab alone', (tester) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, _secondJoint));
      await _openPeople(tester);
      _expectTotal(tester, '310,30 €');

      await _tap(tester, 'stats.filter');
      expect(find.text('Compte joint affiché'), findsOneWidget);
      expect(
        find.byKey(const Key('stats.filter.joint.acc-joint')),
        findsOneWidget,
      );
      for (final id in ['all', 'acc-current', 'acc-joint', 'acc-savings']) {
        expect(find.byKey(Key('stats.filter.account.$id')), findsNothing);
      }
      expect(
        find.byKey(const Key('stats.filter.joint.acc-current')),
        findsNothing,
      );
      await _tap(tester, 'stats.filter.joint.acc-joint2');

      _expectTotal(tester, '42,00 €');
      expect(
        find.descendant(
          of: find.byKey(const Key('stats.filter')),
          matching: find.text('Joint vacances'),
        ),
        findsOneWidget,
      );
      expect(
        _container(tester).read(accountFilterProvider),
        const AccountFilter.all(),
      );
    });
  });

  group('shares', () {
    testWidgets('total, one row per person and what is left to set', (
      tester,
    ) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, _setPersons));
      await _openPeople(tester);

      expect(find.text('Dépenses par personne'), findsOneWidget);
      expect(_said('Novembre 2026 · en cours'), findsWidgets);
      _expectTotal(tester, '310,30 €');
      _expectRow(tester, 'me', 'Hugo', '49 %', '153,20 €');
      _expectRow(tester, 'other', 'Léa', '20 %', '62,00 €');
      _expectRow(tester, 'unset', 'À préciser', '31 %', '95,10 €');
      expect(
        tester.getTopLeft(find.byKey(const Key('stats.people.row.me'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const Key('stats.people.row.other'))).dy,
        ),
      );
    });

    testWidgets('a person without expense stays at 0, « À préciser » at zero '
        'is hidden', (tester) async {
      _size(tester);
      final db = await _db(tester, (db) async {
        await setJointPeople(db);
        for (final id in ['tx-11', 'tx-12', 'tx-13', 'tx-14', 'tx-20']) {
          await setPersonOf(db, id, hugo.id);
        }
      });
      await pumpApp(tester, database: db);
      await _openPeople(tester);

      _expectRow(tester, 'me', 'Hugo', '100 %', '310,30 €');
      _expectRow(tester, 'other', 'Léa', '0 %', '0,00 €');
      expect(find.byKey(const Key('stats.people.row.unset')), findsNothing);
      expect(find.textContaining('Qui a fait'), findsNothing);
    });

    testWidgets('after a share, « Moi » is the person of this phone', (
      tester,
    ) async {
      _size(tester);
      final db = await _db(tester, (db) async {
        final accounts = DriftAccountRepository(db);
        final joint = (await accounts.getById(_joint))!;
        await accounts.update(withPeople(joint, const [hugo, lea], lea.id));
        await setPersonOf(db, 'tx-12', lea.id);
      });
      await pumpApp(tester, database: db);
      await _openPeople(tester);

      _expectRow(tester, 'me', 'Léa', '20 %', '62,00 €');
      _expectRow(tester, 'other', 'Hugo', '0 %', '0,00 €');
    });

    testWidgets('without names, « Moi » and « L\'autre »', (tester) async {
      _size(tester);
      await pumpApp(tester);
      await _openPeople(tester);

      _expectRow(tester, 'me', 'Moi', '0 %', '0,00 €');
      _expectRow(tester, 'other', 'L\'autre', '0 %', '0,00 €');
      _expectRow(tester, 'unset', 'À préciser', '100 %', '310,30 €');
    });
  });

  group('who made it', () {
    testWidgets('3 unset expenses, the most recent, then the others', (
      tester,
    ) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, setJointPeople));
      await _openPeople(tester);

      expect(find.text('Qui a fait ces dépenses ?'), findsOneWidget);
      for (final id in ['tx-14', 'tx-13', 'tx-20']) {
        expect(_assign(id, 'me'), findsOneWidget, reason: id);
        expect(_assign(id), findsOneWidget, reason: id);
      }
      expect(_assign('tx-12'), findsNothing);
      expect(_assign('tx-11'), findsNothing);
      expect(
        tester.getTopLeft(_assign('tx-14')).dy,
        lessThan(tester.getTopLeft(_assign('tx-13')).dy),
      );
      expect(
        tester.getTopLeft(_assign('tx-13')).dy,
        lessThan(tester.getTopLeft(_assign('tx-20')).dy),
      );
      expect(find.text('Voir les 2 autres'), findsOneWidget);

      await _tap(tester, 'stats.people.more');

      expect(_assign('tx-12'), findsOneWidget);
      expect(_assign('tx-11'), findsOneWidget);
    });

    testWidgets('one unset expense: singular question, no « more »', (
      tester,
    ) async {
      _size(tester);
      final db = await _db(tester, (db) async {
        await setJointPeople(db);
        for (final id in ['tx-11', 'tx-12', 'tx-14', 'tx-20']) {
          await setPersonOf(db, id, hugo.id);
        }
        await setPersonOf(db, 'tx-13', 'person-bob');
      });
      await pumpApp(tester, database: db);
      await _openPeople(tester);

      expect(find.text('Qui a fait cette dépense ?'), findsOneWidget);
      expect(_assign('tx-13'), findsOneWidget);
      expect(find.byKey(const Key('stats.people.more')), findsNothing);
      _expectRow(tester, 'unset', 'À préciser', '7 %', '21,00 €');
    });

    testWidgets('tapping a name on a bank-linked expense sets it at once; '
        '« Annuler » restores it', (tester) async {
      _size(tester);
      final db = await _db(tester, setJointPeople);
      await pumpApp(tester, database: db);
      await _openPeople(tester);

      await _tap(tester, 'stats.people.assign.tx-13.other');

      expect(find.byType(Dialog), findsNothing);
      expect(await _personOf(tester, db, 'tx-13'), lea.id);
      expect(_assign('tx-13'), findsNothing);
      _expectRow(tester, 'other', 'Léa', '7 %', '21,00 €');
      _expectRow(tester, 'unset', 'À préciser', '93 %', '289,30 €');
      _expectTotal(tester, '310,30 €');
      expect(
        find.descendant(
          of: find.byKey(const Key('toast.action')),
          matching: find.text('Annuler'),
        ),
        findsOneWidget,
      );

      await _tap(tester, 'toast.action');

      expect(await _personOf(tester, db, 'tx-13'), isNull);
      expect(_assign('tx-13'), findsOneWidget);
      _expectRow(tester, 'other', 'Léa', '0 %', '0,00 €');
      _expectRow(tester, 'unset', 'À préciser', '100 %', '310,30 €');
      await _expireToast(tester);
    });

    testWidgets('on an account without stored persons, both are saved', (
      tester,
    ) async {
      _size(tester);
      final db = await _db(tester);
      await pumpApp(tester, database: db);
      await _openPeople(tester);

      await _tap(tester, 'stats.people.assign.tx-14.other');

      expect(await _personOf(tester, db, 'tx-14'), 'acc-joint:other');
      final account = (await tester.runAsync(
        () => DriftAccountRepository(db).getById(_joint),
      ))!;
      expect([
        for (final Person p in account.people) p.id,
      ], unorderedEquals(['acc-joint:me', 'acc-joint:other']));
      expect(account.myPersonId, 'acc-joint:me');
      _expectRow(tester, 'other', 'L\'autre', '4 %', '12,80 €');
      await _expireToast(tester);
    });

    testWidgets('the buttons say what they assign', (tester) async {
      final handle = tester.ensureSemantics();
      _size(tester);
      await pumpApp(tester, database: await _db(tester, setJointPeople));
      await _openPeople(tester);

      expect(
        _label(tester, 'stats.people.assign.tx-13.other'),
        'Cinéma : fait par Léa',
      );
      expect(
        _label(tester, 'stats.people.assign.tx-13.me'),
        'Cinéma : fait par Hugo',
      );
      handle.dispose();
    });
  });

  group('months', () {
    testWidgets('6 months, each a button announcing its amounts, the chosen '
        'one selected', (tester) async {
      final handle = tester.ensureSemantics();
      _size(tester);
      await pumpApp(tester, database: await _db(tester, _october));
      await _openPeople(tester);

      for (final m in ['06', '07', '08', '09', '10', '11']) {
        expect(
          find.byKey(Key('stats.people.month.2026-$m')),
          findsOneWidget,
          reason: m,
        );
      }
      expect(find.byKey(const Key('stats.people.month.2026-05')), findsNothing);
      expect(
        _label(tester, 'stats.people.month.2026-11'),
        'Novembre : Hugo 153 €, Léa 62 €, À préciser 95 €',
      );
      expect(
        _label(tester, 'stats.people.month.2026-06'),
        'Juin : Hugo 0 €, Léa 0 €',
      );
      expect(
        tester.getSemantics(
          find.byKey(const Key('stats.people.month.2026-11')),
        ),
        isSemantics(isButton: true, isSelected: true),
      );
      expect(
        tester.getSemantics(
          find.byKey(const Key('stats.people.month.2026-10')),
        ),
        isSemantics(isButton: true, isSelected: false),
      );
      handle.dispose();
    });

    testWidgets('tapping a past month changes the total, the shares, the '
        'unset expenses and the categories', (tester) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, _october));
      await _openPeople(tester);

      await _tap(tester, 'stats.people.month.2026-10');

      expect(_said('Octobre 2026'), findsWidgets);
      expect(find.textContaining('· en cours'), findsNothing);
      _expectTotal(tester, '90,00 €');
      _expectRow(tester, 'me', 'Hugo', '0 %', '0,00 €');
      _expectRow(tester, 'other', 'Léa', '33 %', '30,00 €');
      _expectRow(tester, 'unset', 'À préciser', '67 %', '60,00 €');
      expect(_assign('oct-none'), findsOneWidget);
      expect(_assign('tx-14'), findsNothing);
      expect(
        _texts(tester, 'stats.people.category.cat-leisure'),
        contains('60,00 €'),
      );
      expect(
        find.byKey(const Key('stats.people.category.cat-health')),
        findsNothing,
      );
    });

    testWidgets('a month without expense shows 0,00 € and 0 %', (tester) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, _setPersons));
      await _openPeople(tester);

      await _tap(tester, 'stats.people.month.2026-07');

      expect(tester.takeException(), isNull);
      _expectTotal(tester, '0,00 €');
      _expectRow(tester, 'me', 'Hugo', '0 %', '0,00 €');
      _expectRow(tester, 'other', 'Léa', '0 %', '0,00 €');
      expect(find.byKey(const Key('stats.people.row.unset')), findsNothing);
    });
  });

  group('categories', () {
    testWidgets('biggest first, with each person\'s amount, zero shares left '
        'out', (tester) async {
      _size(tester);
      await pumpApp(tester, database: await _db(tester, _setPersons));
      await _openPeople(tester);

      List<String> of(String id) => _texts(tester, 'stats.people.category.$id');
      String all(String id) => of(id).join('|');
      expect(of('cat-groceries'), contains('214,50 €'));
      for (final text in ['Hugo', '153,20 €', 'À préciser', '61,30 €']) {
        expect(all('cat-groceries'), contains(text), reason: text);
      }
      expect(all('cat-groceries'), isNot(contains('Léa')));
      expect(all('cat-restaurants'), contains('Léa'));
      expect(all('cat-restaurants'), isNot(contains('Hugo')));

      double y(String id) =>
          tester.getTopLeft(find.byKey(Key('stats.people.category.$id'))).dy;
      expect(y('cat-groceries'), lessThan(y('cat-restaurants')));
      expect(y('cat-restaurants'), lessThan(y('cat-leisure')));
      expect(y('cat-leisure'), lessThan(y('cat-health')));
    });
  });

  group('layout and language', () {
    for (final (width, scale) in [(320.0, 1.0), (360.0, 1.3)]) {
      testWidgets('no overflow at $width dp x$scale with long names', (
        tester,
      ) async {
        _size(tester, width: width, scale: scale);
        final db = await _db(tester, (db) async {
          final accounts = DriftAccountRepository(db);
          final joint = (await accounts.getById(_joint))!;
          await accounts.update(
            withPeople(joint, const [
              Person(id: 'person-hugo', name: 'Marie-Bénédicte-Alexandrine'),
              Person(id: 'person-lea', name: 'Jean-Christophe-Emmanuel'),
            ], 'person-hugo'),
          );
          await setPersonOf(db, 'tx-11', 'person-hugo');
          await setPersonOf(db, 'tx-12', 'person-lea');
        });
        await pumpApp(tester, database: db);
        await _openPeople(tester);

        expect(find.byKey(const Key('stats.people.total')), findsOneWidget);
        expect(_assign('tx-14'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('English', (tester) async {
      _size(tester);
      await pumpApp(
        tester,
        database: await _db(tester, setJointPeople),
        locale: const Locale('en'),
      );
      await _openPeople(tester, en: true);

      expect(
        find.descendant(
          of: find.byKey(const Key('stats.tab.people')),
          matching: find.text('People'),
        ),
        findsOneWidget,
      );
      _expectTotal(tester, '€310.30');
      expect(find.textContaining('November'), findsWidgets);
      for (final french in ['Dépenses par personne', 'À préciser']) {
        expect(find.textContaining(french), findsNothing, reason: french);
      }
      expect(find.textContaining('Qui a fait'), findsNothing);
      await _tap(tester, 'stats.people.assign.tx-13.other');
      expect(find.text('Undo'), findsOneWidget);
      await _expireToast(tester);
    });
  });
}
