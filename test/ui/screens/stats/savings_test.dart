import 'package:budget/data/db/database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/savings_fixtures.dart';

// Contract of the Savings tab (third tab, after "Catégories"; StatsTab.savings,
// index 2). Clock on 2026-11-27, history of test/helpers/savings_fixtures.dart.
//  - mode pills: Key('stats.savings.mode.all') "Tous les comptes",
//    Key('stats.savings.mode.savings') "Comptes d'épargne"; they replace the
//    account chips (Key('stats.accountChip.*')) on this tab only.
//  - unit: Key('stats.savings.unit.month') "Par mois", '...unit.year'
//    "Par année".
//  - bars: Key('stats.savings.bar.<i>'), oldest first, a Semantics button
//    labelled "mars 2026 : +520 €" (year: "2026 : +1 065 €"; U+2212 for a
//    negative; a zero value has no sign).
//  - detail: Key('stats.savings.detail'), one Text per head, label and value;
//    a zero amount is "0 €" without sign.
//  - tiles: Key('stats.savings.tile.total|average|rate'), label then value.
//  - Key('stats.savings.sub'): the line under the legend.
//  - Key('stats.savings.explain'): the "Comment c'est calculé ?" card.
//  - Key('stats.savings.empty'): the "Aucun compte d'épargne" card, button
//    Key('stats.savings.openAccounts') "Ouvrir Comptes".
//  - legend: the shared Key('chart.legend').

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
  bool withSavings = true,
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedSavingsHistory(db, withSavings: withSavings);
    return db;
  }))!;
  await pumpApp(tester, database: db, locale: locale);
}

Future<void> _openSavings(WidgetTester tester, {bool en = false}) async {
  await tester.tap(find.byTooltip(en ? 'Statistics' : 'Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(en ? 'Savings' : 'Épargne'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// The texts under the widget with [key], joined with `|`, plain spaces.
String _text(WidgetTester tester, String key) {
  final texts = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(Text),
    matchRoot: true,
  );
  expect(texts, findsWidgets, reason: key);
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|')
      .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
}

Finder _bar(int i) => find.byKey(Key('stats.savings.bar.$i'));

void main() {
  group('tab and pills', () {
    testWidgets('"Épargne" is the third tab, between Catégories and Saison', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Statistiques'));
      await tester.pumpAndSettle();

      double x(String label) => tester.getCenter(find.text(label)).dx;
      expect(x('Catégories'), lessThan(x('Épargne')));
      expect(x('Épargne'), lessThan(x('Saison')));
      expect(x('Évolution'), lessThan(x('Catégories')));
      expect(x('Saison'), lessThan(x('Tendance')));
    });

    testWidgets('only two pills: Tous les comptes and Comptes d\'épargne', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('stats.savings.mode.all')),
          matching: find.text('Tous les comptes'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('stats.savings.mode.savings')),
          matching: find.text('Comptes d\'épargne'),
        ),
        findsOneWidget,
      );
      for (final id in ['all', 'acc-current', 'acc-joint', 'acc-savings']) {
        expect(
          find.byKey(Key('stats.accountChip.$id')),
          findsNothing,
          reason: id,
        );
      }
    });

    testWidgets('back on Évolution the account chips and the filter are as '
        'before', (tester) async {
      await _pump(tester);
      await tester.tap(find.byTooltip('Statistiques'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Évolution'));
      await tester.pumpAndSettle();
      await _tap(tester, 'stats.accountChip.acc-joint');
      expect(find.text('Compte joint · nov. 2026'), findsOneWidget);

      await tester.tap(find.text('Épargne'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Évolution'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('stats.savings.mode.all')), findsNothing);
      expect(
        find.byKey(const Key('stats.accountChip.acc-joint')),
        findsOneWidget,
      );
      expect(find.text('Compte joint · nov. 2026'), findsOneWidget);
    });

    testWidgets('choosing a mode does not change the shared account filter', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');

      expect(find.text('Tous les comptes · nov. 2026'), findsOneWidget);
    });
  });

  group('all accounts, by month', () {
    testWidgets('12 bars, the last is the current month and is selected', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);

      for (var i = 0; i < 12; i++) {
        expect(_bar(i), findsOneWidget, reason: '$i');
      }
      expect(_bar(12), findsNothing);
      expect(
        _text(tester, 'stats.savings.detail'),
        'Novembre 2026 · en cours|Revenus|+2 700 €|Dépenses|−2 400 €|'
        'Économies|+300 €',
      );
    });

    testWidgets('title, range and the line under the legend', (tester) async {
      await _pump(tester);
      await _openSavings(tester);

      expect(find.text('Économies : revenus − dépenses'), findsOneWidget);
      expect(find.text('déc. 2025 → nov. 2026'), findsOneWidget);
      expect(
        _text(tester, 'stats.savings.sub'),
        'Tous les comptes · virements entre vos comptes exclus',
      );
      expect(find.text('Par mois'), findsOneWidget);
      expect(find.text('Par année'), findsOneWidget);
    });

    testWidgets('touching March: +520 € (the transfer is not counted)', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);
      await tester.tap(_bar(3));
      await tester.pumpAndSettle();

      expect(
        _text(tester, 'stats.savings.detail'),
        'Mars 2026|Revenus|+2 650 €|Dépenses|−2 130 €|Économies|+520 €',
      );
    });

    testWidgets('a month with expenses above income is a negative bar', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);
      await tester.tap(_bar(0));
      await tester.pumpAndSettle();

      expect(
        _text(tester, 'stats.savings.detail'),
        'Décembre 2025|Revenus|+3 192 €|Dépenses|−3 390 €|Économies|−198 €',
      );
    });

    testWidgets('each bar is a button announced "mars 2026 : +520 €"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      await _openSavings(tester);

      final march = tester.getSemantics(_bar(3));
      expect(march, isSemantics(isButton: true, hasTapAction: true));
      expect(
        march.label.replaceAll(RegExp('[\\u00a0\\u202f]'), ' '),
        'mars 2026 : +520 €',
      );
      expect(
        tester
            .getSemantics(_bar(0))
            .label
            .replaceAll(RegExp('[\\u00a0\\u202f]'), ' '),
        'décembre 2025 : −198 €',
      );
      expect(
        tester
            .getSemantics(_bar(1))
            .label
            .replaceAll(RegExp('[\\u00a0\\u202f]'), ' '),
        'janvier 2026 : 0 €',
      );
      handle.dispose();
    });

    testWidgets('tiles: total 12 mois, moyenne par mois, taux d\'épargne', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);

      expect(_text(tester, 'stats.savings.tile.total'), 'Total 12 mois|+867 €');
      expect(
        _text(tester, 'stats.savings.tile.average'),
        'Moyenne par mois|+72 €',
      );
      expect(
        _text(tester, 'stats.savings.tile.rate'),
        matches(RegExp(r"^Taux d'épargne\|8 ?%$")),
      );
    });

    testWidgets('legend and the "Comment c\'est calculé ?" card', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);

      final legend = _text(tester, 'chart.legend');
      for (final s in ['Mis de côté', 'Dépensé plus que gagné', 'En cours']) {
        expect(legend, contains(s));
      }
      expect(find.text('Comment c\'est calculé ?'), findsOneWidget);
      expect(find.byKey(const Key('stats.savings.explain')), findsOneWidget);
    });
  });

  group('savings accounts', () {
    testWidgets('detail of November: deposits, withdrawals, interest, '
        'variation', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');

      expect(find.text('Versé sur l\'épargne'), findsOneWidget);
      expect(
        _text(tester, 'stats.savings.detail'),
        'Novembre 2026 · en cours|Versements|+300 €|Retraits|0 €|Intérêts|'
        '0 €|Variation|+300 €',
      );
    });

    testWidgets('July: a 600 € withdrawal is a negative bar', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');
      await tester.tap(_bar(7));
      await tester.pumpAndSettle();

      expect(
        _text(tester, 'stats.savings.detail'),
        'Juillet 2026|Versements|0 €|Retraits|−600 €|Intérêts|0 €|'
        'Variation|−600 €',
      );
    });

    testWidgets('December: the 142 € interest counts', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');
      await tester.tap(_bar(0));
      await tester.pumpAndSettle();

      expect(
        _text(tester, 'stats.savings.detail'),
        'Décembre 2025|Versements|+300 €|Retraits|0 €|Intérêts|+142 €|'
        'Variation|+442 €',
      );
    });

    testWidgets('tiles: 442 €, 37 € per month, 4 % of the income', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');

      expect(_text(tester, 'stats.savings.tile.total'), 'Total 12 mois|+442 €');
      expect(
        _text(tester, 'stats.savings.tile.average'),
        'Moyenne par mois|+37 €',
      );
      expect(
        _text(tester, 'stats.savings.tile.rate'),
        matches(RegExp(r'^Part des revenus\|4 ?%$')),
      );
    });

    testWidgets('legend says "Retiré"', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');

      final legend = _text(tester, 'chart.legend');
      expect(legend, contains('Retiré'));
      expect(legend, isNot(contains('Dépensé plus que gagné')));
    });

    testWidgets('changing mode puts the selection back on the current '
        'period', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await tester.tap(_bar(3));
      await tester.pumpAndSettle();
      await _tap(tester, 'stats.savings.mode.savings');

      expect(
        _text(tester, 'stats.savings.detail'),
        startsWith('Novembre 2026 · en cours'),
      );
    });
  });

  group('by year', () {
    testWidgets('one bar per year of the history, the current one selected', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.unit.year');

      for (var i = 0; i < 3; i++) {
        expect(_bar(i), findsOneWidget, reason: '$i');
      }
      expect(_bar(3), findsNothing);
      expect(find.text('2024 → 2026'), findsOneWidget);
      expect(
        _text(tester, 'stats.savings.detail'),
        '2026 · jusqu\'à fin nov.|Revenus|+8 000 €|Dépenses|−6 935 €|'
        'Économies|+1 065 €',
      );
    });

    testWidgets('touching 2025 shows its detail', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.unit.year');
      await tester.tap(_bar(1));
      await tester.pumpAndSettle();

      expect(
        _text(tester, 'stats.savings.detail'),
        '2025|Revenus|+6 192 €|Dépenses|−5 390 €|Économies|+802 €',
      );
    });

    testWidgets('tiles: total since 2024, average per year, rate', (
      tester,
    ) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.unit.year');

      expect(
        _text(tester, 'stats.savings.tile.total'),
        'Total depuis 2024|+2 167 €',
      );
      expect(
        _text(tester, 'stats.savings.tile.average'),
        'Moyenne par an|+722 €',
      );
      expect(
        _text(tester, 'stats.savings.tile.rate'),
        matches(RegExp(r"^Taux d'épargne\|13 ?%$")),
      );
    });

    testWidgets('savings accounts by year: 2025 +442 €, 2026 0 €', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');
      await _tap(tester, 'stats.savings.unit.year');

      String label(int i) => tester
          .getSemantics(_bar(i))
          .label
          .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
      expect(label(1), '2025 : +442 €');
      expect(label(2), '2026 : 0 €');
      handle.dispose();
    });

    testWidgets('every bar shows its value in year mode', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.unit.year');

      for (final v in ['+300 €', '+802 €', '+1 065 €']) {
        final shown = find.byWidgetPredicate(
          (w) =>
              w is Text &&
              (w.data ?? '').replaceAll(RegExp('[\\u00a0\\u202f]'), ' ') == v,
        );
        expect(shown, findsWidgets, reason: v);
      }
    });
  });

  group('no savings account', () {
    testWidgets('Comptes d\'épargne: the "Aucun compte d\'épargne" card, no '
        'bars; Ouvrir Comptes opens the accounts', (tester) async {
      await _pump(tester, withSavings: false);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');

      expect(find.byKey(const Key('stats.savings.empty')), findsOneWidget);
      expect(find.text('Aucun compte d\'épargne'), findsOneWidget);
      expect(_bar(0), findsNothing);
      expect(find.byKey(const Key('stats.savings.detail')), findsNothing);

      await _tap(tester, 'stats.savings.openAccounts');

      expect(find.text('Ouvrir Comptes'), findsNothing);
      expect(find.text('Mes comptes'), findsOneWidget);
    });

    testWidgets('Tous les comptes still shows the chart', (tester) async {
      await _pump(tester, withSavings: false);
      await _openSavings(tester);

      expect(find.byKey(const Key('stats.savings.empty')), findsNothing);
      expect(_bar(11), findsOneWidget);
    });

    testWidgets('with a savings account the card is not shown', (tester) async {
      await _pump(tester);
      await _openSavings(tester);
      await _tap(tester, 'stats.savings.mode.savings');

      expect(find.byKey(const Key('stats.savings.empty')), findsNothing);
    });
  });

  group('English', () {
    testWidgets('tab, pills, units, legend, tiles, bar announcement', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, locale: const Locale('en'));
      await _openSavings(tester, en: true);

      expect(find.text('All accounts'), findsOneWidget);
      expect(find.text('Savings accounts'), findsOneWidget);
      expect(find.text('By month'), findsOneWidget);
      expect(find.text('By year'), findsOneWidget);
      expect(find.text('Savings: income − expenses'), findsOneWidget);
      expect(find.text('How is this calculated?'), findsOneWidget);
      final legend = _text(tester, 'chart.legend');
      for (final s in ['Set aside', 'Spent more than earned', 'In progress']) {
        expect(legend, contains(s));
      }
      expect(
        _text(tester, 'stats.savings.tile.total'),
        startsWith('Total 12 months'),
      );
      expect(
        _text(tester, 'stats.savings.tile.average'),
        startsWith('Average per month'),
      );
      expect(
        _text(tester, 'stats.savings.tile.rate'),
        startsWith('Savings rate'),
      );
      expect(
        _text(tester, 'stats.savings.detail'),
        startsWith('November 2026'),
      );
      expect(tester.getSemantics(_bar(3)).label, 'March 2026: +€520');
      handle.dispose();
    });

    testWidgets('savings mode and the empty card in English', (tester) async {
      await _pump(tester, locale: const Locale('en'), withSavings: false);
      await _openSavings(tester, en: true);
      await _tap(tester, 'stats.savings.mode.savings');

      expect(find.text('No savings account'), findsOneWidget);
      expect(find.text('Open Accounts'), findsOneWidget);
    });
  });
}
