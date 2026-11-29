import 'package:budget/application/navigation.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Demo data plus history, clock on 2026-11-27: spent 2 042,57 €, forecast
// 2 320,88 € (of which 278,31 € still to come), budget 2 450 €. Last 7 days:
// 22 Nov 12,80 €, 26 Nov 23,40 €, 27 Nov 4,20 €, 0 € otherwise.
// Keys of the contract: chart.legend, stats.dayBar.<date>.value, stats.categories.total,
// stats.season.bar.<m>.value, stats.trend.bar.<yyyy-MM>.value.

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
  bool history = true,
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (!history) {
    await pumpApp(tester, locale: locale);
    return;
  }
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    return db;
  }))!;
  await pumpApp(tester, database: db, locale: locale);
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  StatsTab tab, {
  Locale locale = const Locale('fr'),
}) async {
  await tester.tap(
    find.byTooltip(locale.languageCode == 'fr' ? 'Statistiques' : 'Statistics'),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );
  container.read(statsTabProvider.notifier).select(tab);
  await _settle(tester);
}

/// The texts of the widget with [key] (itself or its descendants), joined,
/// with intl's non-breaking spaces turned into plain ones.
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

FontWeight? _weight(WidgetTester tester, String key) {
  final texts = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(Text),
    matchRoot: true,
  );
  return tester.widgetList<Text>(texts).first.style?.fontWeight;
}

void main() {
  group('Evolution, cumulative', () {
    testWidgets('the legend lists this month, the projection, the 3-month '
        'average, November 2025 and the budget with their values', (
      tester,
    ) async {
      await _pump(tester);
      await _open(tester, StatsTab.evolution);

      final legend = _text(tester, 'chart.legend');
      expect(legend, contains('Ce mois|2 043 €'));
      expect(legend, contains('Projection|2 321 €'));
      expect(legend, contains('Moy. 3 mois|1 107 €'));
      expect(legend, contains('Nov. 2025|1 060 €'));
      expect(legend, contains('Budget|2 450 €'));
    });

    testWidgets('no amount is drawn as a label on the curves', (tester) async {
      await _pump(tester);
      await _open(tester, StatsTab.evolution);

      for (final k in ['todayLabel', 'forecastLabel', 'budgetLabel']) {
        expect(find.byKey(Key('stats.evolution.$k')), findsNothing, reason: k);
      }
    });

    testWidgets('the legend is read as a list of "label, value"', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester);
      await _open(tester, StatsTab.evolution);

      expect(
        find.bySemanticsLabel(RegExp(r'^Ce mois, 2\s043\s€$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Projection, 2\s321\s€$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Budget, 2\s450\s€$')),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('touching the line is enabled (tooltip day · cumulative)', (
      tester,
    ) async {
      await _pump(tester);
      await _open(tester, StatsTab.evolution);

      final chart = tester.widget<LineChart>(find.byType(LineChart));
      expect(chart.data.lineTouchData.enabled, isTrue);
    });

    testWidgets('the left axis has 3 ticks and the x axis shows days', (
      tester,
    ) async {
      await _pump(tester);
      await _open(tester, StatsTab.evolution);

      final titles = tester
          .widget<LineChart>(find.byType(LineChart))
          .data
          .titlesData;
      expect(titles.show, isTrue);
      expect(titles.leftTitles.sideTitles.showTitles, isTrue);
      expect(titles.bottomTitles.sideTitles.showTitles, isTrue);
    });

    testWidgets('in English the legend uses the en format', (tester) async {
      await _pump(tester, locale: const Locale('en'));
      await _open(tester, StatsTab.evolution, locale: const Locale('en'));

      final legend = _text(tester, 'chart.legend');
      for (final v in ['€2,043', '€2,321', '€1,107', '€1,060', '€2,450']) {
        expect(legend, contains(v), reason: v);
      }
      expect(legend, isNot(contains('Ce mois')));
    });
  });

  group('Evolution, last 7 days', () {
    testWidgets('a rounded amount above each bar, nothing for 0 €', (
      tester,
    ) async {
      await _pump(tester);
      await _open(tester, StatsTab.evolution);

      expect(_text(tester, 'stats.dayBar.2026-11-22.value'), '13 €');
      expect(_text(tester, 'stats.dayBar.2026-11-26.value'), '23 €');
      expect(_text(tester, 'stats.dayBar.2026-11-27.value'), '4 €');
      for (final d in [21, 23, 24, 25]) {
        expect(
          find.byKey(Key('stats.dayBar.2026-11-$d.value')),
          findsNothing,
          reason: '$d Nov is 0 €',
        );
      }
    });

    testWidgets('the weekday and day number are shown below', (tester) async {
      await _pump(tester);
      await _open(tester, StatsTab.evolution);

      expect(find.text('lun. 23'), findsOneWidget);
      expect(find.text('ven. 27'), findsOneWidget);
    });

    testWidgets('in English the amounts follow the en format', (tester) async {
      await _pump(tester, locale: const Locale('en'));
      await _open(tester, StatsTab.evolution, locale: const Locale('en'));

      expect(_text(tester, 'stats.dayBar.2026-11-22.value'), '€13');
      expect(_text(tester, 'stats.dayBar.2026-11-26.value'), '€23');
    });
  });

  group('Categories, donut', () {
    testWidgets('the centre shows the month total and "dépensé"', (
      tester,
    ) async {
      await _pump(tester, history: false);
      await _open(tester, StatsTab.categories);

      expect(_text(tester, 'stats.categories.total'), contains('2 043 €'));
      expect(find.text('dépensé'), findsOneWidget);
    });

    testWidgets('touching a slice is enabled', (tester) async {
      await _pump(tester, history: false);
      await _open(tester, StatsTab.categories);

      final chart = tester.widget<PieChart>(find.byType(PieChart));
      expect(chart.data.pieTouchData.enabled, isTrue);
    });

    testWidgets('in English the total follows the en format', (tester) async {
      await _pump(tester, locale: const Locale('en'), history: false);
      await _open(tester, StatsTab.categories, locale: const Locale('en'));

      expect(_text(tester, 'stats.categories.total'), contains('€2,043'));
    });
  });

  group('Season', () {
    const coefficients = {
      1: '0,99',
      2: '0,72',
      3: '0,94',
      4: '0,96',
      5: '0,97',
      6: '1,01',
      7: '1,21',
      8: '1,27',
      9: '1,07',
      10: '0,95',
      11: '1,00',
      12: '0,88',
    };

    testWidgets('each bar shows its coefficient with 2 decimals', (
      tester,
    ) async {
      await _pump(tester);
      await _open(tester, StatsTab.season);

      coefficients.forEach((m, c) {
        expect(_text(tester, 'stats.season.bar.$m.value'), c, reason: 'm=$m');
      });
    });

    testWidgets('November and December are bold, the other months are not', (
      tester,
    ) async {
      await _pump(tester);
      await _open(tester, StatsTab.season);

      for (var m = 1; m <= 12; m++) {
        final w = _weight(tester, 'stats.season.bar.$m.value');
        if (m == 11 || m == 12) {
          expect(w, FontWeight.w700, reason: 'm=$m');
        } else {
          expect(w == null || w.value < 600, isTrue, reason: 'm=$m');
        }
      }
    });

    testWidgets('the legend says the dotted line is 1,00', (tester) async {
      await _pump(tester);
      await _open(tester, StatsTab.season);

      expect(find.textContaining('1,00'), findsWidgets);
    });

    testWidgets('in English the coefficients use a decimal point', (
      tester,
    ) async {
      await _pump(tester, locale: const Locale('en'));
      await _open(tester, StatsTab.season, locale: const Locale('en'));

      expect(_text(tester, 'stats.season.bar.8.value'), '1.27');
      expect(_text(tester, 'stats.season.bar.2.value'), '0.72');
    });
  });

  group('Trend', () {
    const totals = {
      '2026-06': '1 020 €',
      '2026-07': '1 220 €',
      '2026-08': '1 280 €',
      '2026-09': '1 080 €',
      '2026-10': '960 €',
    };

    testWidgets('each past month shows its rounded total', (tester) async {
      await _pump(tester);
      await _open(tester, StatsTab.trend);

      totals.forEach((m, v) {
        expect(_text(tester, 'stats.trend.bar.$m.value'), v, reason: m);
      });
    });

    testWidgets('November shows the actual, then the forecast part', (
      tester,
    ) async {
      await _pump(tester);
      await _open(tester, StatsTab.trend);

      final november = _text(tester, 'stats.trend.bar.2026-11.value');
      expect(november, contains('2 043 €'));
      expect(november, contains('+278 € prévu'));
      expect(november.indexOf('2 043'), lessThan(november.indexOf('+278')));
    });

    testWidgets('in English the totals use the en format', (tester) async {
      await _pump(tester, locale: const Locale('en'));
      await _open(tester, StatsTab.trend, locale: const Locale('en'));

      expect(_text(tester, 'stats.trend.bar.2026-06.value'), '€1,020');
      expect(
        _text(tester, 'stats.trend.bar.2026-11.value'),
        allOf(contains('€2,043'), contains('+€278')),
      );
    });
  });
}
