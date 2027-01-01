import 'dart:ui' show CheckedState;

import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/application/savings.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/stats/savings.dart';
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/savings_fixtures.dart';

// Contract of ticket stats/05: scrollable tabs Key('stats.tab.<evolution|
// categories|people|savings|season|trend>'), header filter button Key('stats.filter'),
// sheet rows Key('stats.filter.account.<all|id>') and
// Key('stats.filter.savings.<all|savings>'). No more account chips.

const _tabs = [
  'evolution',
  'categories',
  'people',
  'savings',
  'season',
  'trend',
];

Future<AppDatabase> _historyDb(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      return db;
    }))!;

void _size(WidgetTester tester, double width, {double scale = 1}) {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

Future<void> _openStats(WidgetTester tester, {bool en = false}) async {
  await tester.tap(find.byTooltip(en ? 'Statistics' : 'Statistiques'));
  await tester.pumpAndSettle();
}

Future<void> _tab(WidgetTester tester, String name) async {
  await tester.tap(find.byKey(Key('stats.tab.$name')));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

String _texts(WidgetTester tester, Finder root) => [
  for (final w in tester.widgetList<Text>(
    find.descendant(of: root, matching: find.byType(Text)),
  ))
    w.data ?? '',
].join('|').replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');

Finder get _filter => find.byKey(const Key('stats.filter'));

({bool radio, bool checked, bool group}) _radio(
  WidgetTester tester,
  String key,
) {
  var radio = false;
  var checked = false;
  var group = false;
  void visit(SemanticsNode node) {
    final flags = node.getSemanticsData().flagsCollection;
    if (flags.isChecked != CheckedState.none) radio = true;
    if (flags.isChecked == CheckedState.isTrue) checked = true;
    if (flags.isInMutuallyExclusiveGroup) group = true;
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(tester.getSemantics(find.byKey(Key(key))));
  return (radio: radio, checked: checked, group: group);
}

void main() {
  group('tabs', () {
    for (final (width, scale) in [(320.0, 1.0), (360.0, 1.3)]) {
      testWidgets('no overflow at $width dp x$scale; Tendance is reached by '
          'scrolling and tapping it shows it entirely', (tester) async {
        _size(tester, width, scale: scale);
        await pumpApp(tester);
        await _openStats(tester);

        expect(tester.takeException(), isNull);
        for (final t in _tabs) {
          expect(find.byKey(Key('stats.tab.$t')), findsOneWidget, reason: t);
        }
        expect(
          tester.getRect(find.byKey(const Key('stats.tab.trend'))).right,
          greaterThan(width),
        );

        // Scroll the bar until Tendance's centre is on screen (its right
        // edge still clipped), then tap it: it must be brought fully in view.
        final trend = find.byKey(const Key('stats.tab.trend'));
        for (var i = 0; i < 40 && tester.getCenter(trend).dx > width - 4; i++) {
          await tester.dragFrom(
            Offset(width / 2, tester.getCenter(trend).dy),
            const Offset(-60, 0),
          );
          await tester.pumpAndSettle();
        }
        expect(tester.getCenter(trend).dx, lessThanOrEqualTo(width));
        await _tab(tester, 'trend');

        final r = tester.getRect(find.byKey(const Key('stats.tab.trend')));
        expect(r.left, greaterThanOrEqualTo(0));
        expect(r.right, lessThanOrEqualTo(width));
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
            of: find.byKey(const Key('stats.tab.trend')),
            matching: find.text('Tendance'),
          ),
          findsOneWidget,
        );
      });
    }

    testWidgets('full labels, in order, with an icon each', (tester) async {
      _size(tester, 800);
      await pumpApp(tester);
      await _openStats(tester);

      const labels = [
        'Évolution',
        'Catégories',
        'Personnes',
        'Épargne',
        'Saison',
        'Tendance',
      ];
      var previous = -1.0;
      for (var i = 0; i < 6; i++) {
        final tab = find.byKey(Key('stats.tab.${_tabs[i]}'));
        expect(
          find.descendant(of: tab, matching: find.text(labels[i])),
          findsOneWidget,
        );
        expect(
          find.descendant(of: tab, matching: find.byType(Icon)),
          findsOneWidget,
          reason: labels[i],
        );
        final x = tester.getCenter(tab).dx;
        expect(x, greaterThan(previous));
        previous = x;
      }
    });

    testWidgets('the selected tab is announced as selected', (tester) async {
      _size(tester, 800);
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await _openStats(tester);
      await _tab(tester, 'categories');

      expect(
        tester.getSemantics(find.byKey(const Key('stats.tab.categories'))),
        isSemantics(isSelected: true),
      );
      expect(
        tester.getSemantics(find.byKey(const Key('stats.tab.evolution'))),
        isNot(isSemantics(isSelected: true)),
      );
      handle.dispose();
    });

    testWidgets('no row of account chips under the tabs', (tester) async {
      _size(tester, 800);
      await pumpApp(tester);
      await _openStats(tester);

      for (final id in ['all', 'acc-current', 'acc-joint', 'acc-savings']) {
        expect(find.byKey(Key('stats.accountChip.$id')), findsNothing);
      }
      await _tab(tester, 'savings');
      expect(find.byKey(const Key('stats.savings.mode.all')), findsNothing);
      expect(find.byKey(const Key('stats.savings.mode.savings')), findsNothing);
    });
  });

  group('filter button and sheet', () {
    testWidgets('the header shows the choice, without the month', (
      tester,
    ) async {
      _size(tester, 800);
      await pumpApp(tester);
      await _openStats(tester);

      expect(
        find.descendant(of: _filter, matching: find.text('Tous les comptes')),
        findsOneWidget,
      );
      expect(find.text('Tous les comptes · nov. 2026'), findsNothing);
      expect(_filter, findsOneWidget);
      expect(tester.getSize(_filter).height, greaterThanOrEqualTo(44));
    });

    testWidgets('Évolution: sheet "Comptes affichés" › Joint filters the '
        'total, closes, renames the button and filters the home', (
      tester,
    ) async {
      _size(tester, 800);
      await pumpApp(tester, database: await _historyDb(tester));
      await _openStats(tester);
      await _tab(tester, 'evolution');
      String legend() => _texts(tester, find.byKey(const Key('chart.legend')));
      expect(legend(), contains('Ce mois|2 043 €'));

      await _tap(tester, 'stats.filter');
      expect(find.text('Comptes affichés'), findsOneWidget);
      await _tap(tester, 'stats.filter.account.acc-joint');

      expect(find.text('Comptes affichés'), findsNothing);
      expect(
        find.descendant(of: _filter, matching: find.text('Compte joint')),
        findsOneWidget,
      );
      expect(legend(), contains('Ce mois|310 €'));
      expect(
        _container(tester).read(accountFilterProvider),
        const AccountFilter.account('acc-joint'),
      );
    });

    testWidgets('the sheet lists all accounts with their balance and the '
        'filled circle is on the current choice', (tester) async {
      _size(tester, 800);
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await _openStats(tester);
      await _tap(tester, 'stats.filter');

      String row(String id) =>
          _texts(tester, find.byKey(Key('stats.filter.account.$id')));
      expect(row('all'), contains('Tous les comptes'));
      expect(row('all'), contains('Tous les comptes réunis'));
      expect(row('acc-current'), contains('Compte courant'));
      expect(row('acc-joint'), contains('Compte joint'));
      expect(row('acc-joint'), contains('Solde 964,10 €'));
      expect(row('acc-savings'), contains('Livret A'));
      expect(row('acc-savings'), contains('Solde '));

      for (final id in ['all', 'acc-current', 'acc-joint', 'acc-savings']) {
        final r = _radio(tester, 'stats.filter.account.$id');
        expect(r.radio, isTrue, reason: id);
        expect(r.group, isTrue, reason: id);
        expect(r.checked, id == 'all', reason: id);
      }
      handle.dispose();
    });

    testWidgets('the filter follows the tabs: Joint stays on Catégories, '
        'Saison and Tendance', (tester) async {
      _size(tester, 800);
      await pumpApp(tester);
      await _openStats(tester);
      await _tap(tester, 'stats.filter');
      await _tap(tester, 'stats.filter.account.acc-joint');

      for (final t in ['categories', 'season', 'trend']) {
        await _tab(tester, t);
        expect(
          find.descendant(of: _filter, matching: find.text('Compte joint')),
          findsOneWidget,
          reason: t,
        );
        await _tap(tester, 'stats.filter');
        expect(find.text('Comptes affichés'), findsOneWidget, reason: t);
        expect(
          _radio(tester, 'stats.filter.account.acc-joint').checked,
          isTrue,
          reason: t,
        );
        await _tap(tester, 'stats.filter.account.acc-joint');
      }
    });

    testWidgets('a filter chosen on the home shows in the button', (
      tester,
    ) async {
      _size(tester, 800);
      await pumpApp(tester);
      await tester.tap(find.text('Joint'));
      await tester.pumpAndSettle();
      await _openStats(tester);

      expect(
        find.descendant(of: _filter, matching: find.text('Compte joint')),
        findsOneWidget,
      );
    });

    testWidgets('the button announces "Comptes affichés : Joint. Changer"', (
      tester,
    ) async {
      _size(tester, 800);
      final handle = tester.ensureSemantics();
      await pumpApp(tester);
      await _openStats(tester);
      await _tap(tester, 'stats.filter');
      await _tap(tester, 'stats.filter.account.acc-joint');

      expect(
        find.bySemanticsLabel(
          RegExp(r'^Comptes affichés : .*[Jj]oint\. Changer$'),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('Épargne: sheet "Épargne calculée sur", the account filter '
        'is neither read nor changed, back on Évolution it is intact', (
      tester,
    ) async {
      _size(tester, 800);
      final db = (await tester.runAsync(() async {
        final db = AppDatabase(NativeDatabase.memory());
        await seedSavingsHistory(db);
        return db;
      }))!;
      await pumpApp(tester, database: db);
      await _openStats(tester);
      await _tab(tester, 'evolution');
      await _tap(tester, 'stats.filter');
      await _tap(tester, 'stats.filter.account.acc-joint');

      await _tab(tester, 'savings');
      // The history has a savings account: the tab opens on it.
      expect(
        find.descendant(of: _filter, matching: find.text('Comptes d\'épargne')),
        findsOneWidget,
      );
      await _tap(tester, 'stats.filter');
      expect(find.text('Épargne calculée sur'), findsOneWidget);
      expect(find.text('Comptes affichés'), findsNothing);
      expect(
        _texts(tester, find.byKey(const Key('stats.filter.savings.all'))),
        contains('Revenus − dépenses, quel que soit le compte'),
      );
      expect(
        _texts(tester, find.byKey(const Key('stats.filter.savings.savings'))),
        contains("Seulement ce qui a été versé sur vos comptes d'épargne"),
      );
      expect(
        find.byKey(const Key('stats.filter.account.acc-joint')),
        findsNothing,
      );

      await _tap(tester, 'stats.filter.savings.all');

      expect(find.text('Épargne calculée sur'), findsNothing);
      expect(
        _container(tester).read(savingsViewProvider).mode,
        SavingsMode.all,
      );
      expect(find.text('Économies : revenus − dépenses'), findsWidgets);
      expect(
        find.descendant(of: _filter, matching: find.text('Tous les comptes')),
        findsOneWidget,
      );
      expect(
        _container(tester).read(accountFilterProvider),
        const AccountFilter.account('acc-joint'),
      );

      await _tab(tester, 'evolution');
      expect(
        find.descendant(of: _filter, matching: find.text('Compte joint')),
        findsOneWidget,
      );
    });

    testWidgets('Épargne: the button is announced "Épargne calculée sur : '
        'Comptes d\'épargne. Changer"', (tester) async {
      _size(tester, 800);
      final handle = tester.ensureSemantics();
      final db = (await tester.runAsync(() async {
        final db = AppDatabase(NativeDatabase.memory());
        await seedSavingsHistory(db);
        return db;
      }))!;
      await pumpApp(tester, database: db);
      await _openStats(tester);
      await _tab(tester, 'savings');

      expect(
        find.bySemanticsLabel(
          'Épargne calculée sur : Comptes d\'épargne. Changer',
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('English texts', (tester) async {
      _size(tester, 800);
      final db = (await tester.runAsync(() async {
        final db = AppDatabase(NativeDatabase.memory());
        await seedSavingsHistory(db);
        return db;
      }))!;
      await pumpApp(tester, database: db, locale: const Locale('en'));
      await _openStats(tester, en: true);

      await _tap(tester, 'stats.filter');
      expect(find.text('Accounts shown'), findsOneWidget);
      expect(find.text('All accounts'), findsWidgets);
      await _tap(tester, 'stats.filter.account.all');

      await _tab(tester, 'savings');
      await _tap(tester, 'stats.filter');
      expect(find.text('Savings based on'), findsOneWidget);
      expect(find.text('All accounts'), findsWidgets);
      expect(
        find.descendant(
          of: find.byKey(const Key('stats.filter.savings.savings')),
          matching: find.text('Savings accounts'),
        ),
        findsOneWidget,
      );
    });
  });
}
