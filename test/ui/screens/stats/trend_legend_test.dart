import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/widgets/dark_card.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Demo history, clock on 2026-11-27: June 1 020 €, July 1 220 €, August
// 1 280 €, September 1 080 €, October 960 €, November 2 043 € spent + 278 €
// forecast, budget 2 450 €.
// Contract: the value of a month is Key('stats.trend.bar.<yyyy-mm>.value'),
// drawn below Key('stats.trend.label.<yyyy-mm>'); the legend is chart.legend.

Future<void> _pump(
  WidgetTester tester, {
  required Future<AppDatabase?> Function() database,
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(database));
  await pumpApp(tester, database: db);
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tendance'));
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

Future<AppDatabase?> _history() async {
  final db = AppDatabase(NativeDatabase.memory());
  await seedDemoWithHistory(db);
  return db;
}

/// Demo data without history plus one 800,00 € expense in October.
Future<AppDatabase?> _octoberOnly() async {
  final db = AppDatabase(NativeDatabase.memory());
  await DemoData.seed(db);
  await DriftTransactionRepository(db).add(
    Transaction(
      id: 'oct-housing',
      accountId: DemoData.currentAccountId,
      date: DateTime(2026, 10, 3),
      amount: const Money(-80000),
      categoryId: 'cat-housing',
      label: 'Loyer octobre',
      source: TransactionSource.bank,
    ),
  );
  return db;
}

Future<AppDatabase?> _noHistory() async {
  final db = AppDatabase(NativeDatabase.memory());
  await DemoData.seed(db);
  return db;
}

String _value(WidgetTester tester, String month) => tester
    .widget<Text>(find.byKey(Key('stats.trend.bar.$month.value')))
    .data!
    .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');

String _legend(WidgetTester tester) {
  final texts = find.descendant(
    of: find.byKey(const Key('chart.legend')),
    matching: find.byType(Text),
    matchRoot: true,
  );
  expect(texts, findsWidgets);
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|')
      .replaceAll(RegExp('[\\u00a0\\u202f]'), ' ');
}

void main() {
  testWidgets('the Trend chart is on a light card with its month range', (
    tester,
  ) async {
    await _pump(tester, database: _history);

    expect(find.byType(DarkCard), findsNothing);
    expect(find.text('6 derniers mois'), findsOneWidget);
    expect(find.text('juin → nov. 2026'), findsOneWidget);
  });

  testWidgets('the value of each month is below its label, w600 and 11 pt', (
    tester,
  ) async {
    await _pump(tester, database: _history);

    for (final m in [
      '2026-06',
      '2026-07',
      '2026-08',
      '2026-09',
      '2026-10',
      '2026-11',
    ]) {
      final value = find.byKey(Key('stats.trend.bar.$m.value'));
      final label = find.byKey(Key('stats.trend.label.$m'));
      expect(value, findsOneWidget, reason: m);
      expect(
        tester.getTopLeft(value).dy,
        greaterThanOrEqualTo(tester.getCenter(label).dy),
        reason: '$m value under its label',
      );
      final style = tester.widget<Text>(value).style;
      expect(style?.fontSize, greaterThanOrEqualTo(11), reason: m);
      expect(style?.fontWeight?.value, greaterThanOrEqualTo(600), reason: m);
    }
    expect(_value(tester, '2026-06'), '1 020 €');
    expect(_value(tester, '2026-10'), '960 €');
  });

  testWidgets('November shows only its actual under the label, the forecast '
      'part goes to the legend', (tester) async {
    await _pump(tester, database: _history);

    expect(_value(tester, '2026-11'), '2 043 €');
    expect(find.textContaining('+278'), findsOneWidget);
  });

  testWidgets('the budget is not written on the budget line', (tester) async {
    await _pump(tester, database: _history);

    expect(find.byKey(const Key('stats.trend.budgetLine')), findsOneWidget);
    expect(find.text('Budget'), findsOneWidget);
  });

  testWidgets('the legend gives Réel, the forecast part and the budget', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, database: _history);

    final legend = _legend(tester);
    expect(legend, startsWith('Réel'));
    expect(legend, contains('Prévu d\'ici fin nov.|+278 €'));
    expect(legend, contains('Budget|2 450 €'));
    expect(
      find.bySemanticsLabel(RegExp(r'^Budget, 2\s450\s€$')),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('a month without data shows "—", not "0 €"', (tester) async {
    await _pump(tester, database: _octoberOnly);

    expect(_value(tester, '2026-10'), '800 €');
    for (final m in ['2026-06', '2026-07', '2026-08', '2026-09']) {
      expect(_value(tester, m), '—', reason: m);
    }
    expect(find.text('0 €'), findsNothing);
  });

  testWidgets('with no past month with data, a message replaces the bars', (
    tester,
  ) async {
    await _pump(tester, database: _noHistory);

    expect(find.textContaining('Pas encore assez d\'historique'), findsOne);
    expect(find.byKey(const Key('stats.trend.bar.2026-06')), findsNothing);
  });
}
