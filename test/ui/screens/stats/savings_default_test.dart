import 'dart:ui' show CheckedState, FontFeature;

import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_account_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/savings_fixtures.dart';

// Savings tab, ticket T06: default mode follows the accounts, sheet order and
// sub-labels, three tiles of the same format.

Future<AppDatabase> _db(WidgetTester tester, {bool withSavings = true}) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedSavingsHistory(db, withSavings: withSavings);
      return db;
    }))!;

void _size(WidgetTester tester, double width) {
  tester.view.physicalSize = Size(width, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<AppDatabase> _openSavings(
  WidgetTester tester, {
  double width = 800,
  bool withSavings = true,
  Locale locale = const Locale('fr'),
}) async {
  _size(tester, width);
  final db = await _db(tester, withSavings: withSavings);
  await pumpApp(tester, database: db, locale: locale);
  await tester.tap(
    find.byTooltip(locale.languageCode == 'en' ? 'Statistics' : 'Statistiques'),
  );
  await tester.pumpAndSettle();
  await _tab(tester, 'savings');
  return db;
}

Future<void> _tab(WidgetTester tester, String name) async {
  final f = find.byKey(Key('stats.tab.$name'));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final f = find.byKey(Key(key));
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder get _filter => find.byKey(const Key('stats.filter'));

String _texts(WidgetTester tester, Finder root) => [
  for (final w in tester.widgetList<Text>(
    find.descendant(of: root, matching: find.byType(Text)),
  ))
    w.data ?? '',
].join('|').replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');

bool _checked(WidgetTester tester, String key) {
  var checked = false;
  void visit(SemanticsNode node) {
    if (node.getSemanticsData().flagsCollection.isChecked ==
        CheckedState.isTrue) {
      checked = true;
    }
    node.visitChildren((c) {
      visit(c);
      return true;
    });
  }

  visit(tester.getSemantics(find.byKey(Key(key))));
  return checked;
}

const _tiles = ['total', 'average', 'rate'];

Finder _tile(String t) => find.byKey(Key('stats.savings.tile.$t'));

Finder _value(String t) =>
    find.descendant(of: _tile(t), matching: find.byType(Text)).last;

void _expectAligned(WidgetTester tester) {
  final heights = {for (final t in _tiles) tester.getRect(_tile(t)).height};
  expect(heights, hasLength(1), reason: 'tile heights $heights');
  final tops = {for (final t in _tiles) tester.getTopLeft(_value(t)).dy};
  expect(tops, hasLength(1), reason: 'value tops $tops');
  final sizes = {for (final t in _tiles) tester.getRect(_value(t)).height};
  expect(sizes, hasLength(1), reason: 'value heights $sizes');
}

void main() {
  group('default mode', () {
    testWidgets('with a savings account the tab opens on Comptes d\'épargne', (
      tester,
    ) async {
      await _openSavings(tester);

      expect(
        find.descendant(of: _filter, matching: find.text('Comptes d\'épargne')),
        findsOneWidget,
      );
      expect(find.text('Versé sur l\'épargne'), findsOneWidget);
      expect(find.text('Aucun compte d\'épargne'), findsNothing);
    });

    testWidgets('the default follows the accounts until a choice is made', (
      tester,
    ) async {
      final db = await _openSavings(tester, withSavings: false);
      expect(
        find.descendant(of: _filter, matching: find.text('Tous les comptes')),
        findsOneWidget,
      );
      expect(find.text('Économies : revenus − dépenses'), findsOneWidget);
      expect(find.byKey(const Key('stats.savings.empty')), findsNothing);

      await tester.runAsync(
        () => DriftAccountRepository(db).add(savingsAccount),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: _filter, matching: find.text('Comptes d\'épargne')),
        findsOneWidget,
      );
      expect(find.text('Versé sur l\'épargne'), findsOneWidget);
      await _tap(tester, 'stats.filter');
      expect(_checked(tester, 'stats.filter.savings.savings'), isTrue);
    });

    testWidgets('an explicit Tous les comptes stays after another tab', (
      tester,
    ) async {
      await _openSavings(tester);
      expect(find.text('Versé sur l\'épargne'), findsOneWidget);
      await _tap(tester, 'stats.filter');
      await _tap(tester, 'stats.filter.savings.all');
      await _tab(tester, 'evolution');
      await _tab(tester, 'savings');

      expect(
        find.descendant(of: _filter, matching: find.text('Tous les comptes')),
        findsOneWidget,
      );
      expect(find.text('Économies : revenus − dépenses'), findsOneWidget);
    });
  });

  group('sheet', () {
    testWidgets('Comptes d\'épargne first, with its new sub-label, checked '
        'by default', (tester) async {
      await _openSavings(tester);
      await _tap(tester, 'stats.filter');

      final savings = find.byKey(const Key('stats.filter.savings.savings'));
      final all = find.byKey(const Key('stats.filter.savings.all'));
      expect(
        tester.getTopLeft(savings).dy,
        lessThan(tester.getTopLeft(all).dy),
      );
      expect(
        _texts(tester, savings),
        contains('Seulement ce qui a été versé sur vos comptes d\'épargne'),
      );
      expect(
        _texts(tester, all),
        contains('Revenus − dépenses, quel que soit le compte'),
      );
      expect(_checked(tester, 'stats.filter.savings.savings'), isTrue);
      expect(_checked(tester, 'stats.filter.savings.all'), isFalse);
    });

    testWidgets('English sub-label', (tester) async {
      await _openSavings(tester, locale: const Locale('en'));
      await _tap(tester, 'stats.filter');

      expect(
        _texts(tester, find.byKey(const Key('stats.filter.savings.savings'))),
        contains('Only what was paid into your savings accounts'),
      );
    });
  });

  group('tiles', () {
    for (final byYear in [false, true]) {
      testWidgets('390 dp ${byYear ? 'by year' : 'by month'}: same height, '
          'amounts on one line, same size', (tester) async {
        await _openSavings(tester, width: 390);
        if (byYear) await _tap(tester, 'stats.savings.unit.year');

        expect(tester.takeException(), isNull);
        _expectAligned(tester);
        for (final t in _tiles) {
          expect(
            tester.getRect(_value(t)).bottom,
            tester.getRect(_tile(t)).bottom - 12,
            reason: '$t amount sits at the bottom',
          );
        }
      });
    }

    testWidgets('amount style: 15 w600, tabular figures, spacing -0.3', (
      tester,
    ) async {
      await _openSavings(tester, width: 390);

      for (final t in _tiles) {
        final style = tester.widget<Text>(_value(t)).style!;
        expect(style.fontSize, 15, reason: t);
        expect(style.fontWeight, FontWeight.w600, reason: t);
        expect(style.letterSpacing, -0.3, reason: t);
        expect(
          style.fontFeatures,
          contains(const FontFeature.tabularFigures()),
          reason: t,
        );
      }
    });

    testWidgets('the label zone is two lines tall even for a short label', (
      tester,
    ) async {
      await _openSavings(tester, width: 800);

      // 12 padding + 2 lines of 13 + 4 gap before the amount.
      for (final t in _tiles) {
        expect(
          tester.getTopLeft(_value(t)).dy - tester.getTopLeft(_tile(t)).dy,
          greaterThanOrEqualTo(12 + 26),
          reason: t,
        );
      }
      _expectAligned(tester);
    });

    testWidgets('320 dp: no overflow, one common size', (tester) async {
      await _openSavings(tester, width: 320);

      expect(tester.takeException(), isNull);
      _expectAligned(tester);
      for (final t in _tiles) {
        final tile = tester.getRect(_tile(t));
        final value = tester.getRect(_value(t));
        expect(value.left, greaterThanOrEqualTo(tile.left), reason: t);
        expect(value.right, lessThanOrEqualTo(tile.right), reason: t);
      }
    });

    testWidgets('320 dp by year: no overflow, one common size', (tester) async {
      await _openSavings(tester, width: 320);
      await _tap(tester, 'stats.savings.unit.year');

      expect(tester.takeException(), isNull);
      _expectAligned(tester);
    });
  });
}
