import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:drift/native.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Demo data (no history), clock on 2026-11-27, current account: balance
// 2 148,62 € today, low 2 094,42 € on 30 Nov, high 4 344,42 € on 1 Dec (the
// salary), 3 454,42 € on 2 Dec (the rent leaves), 3 076,42 € on 9 Dec,
// 3 022,95 € in 30 days. A past expense of 2 500 € moves the whole curve
// down: low -405,58 €, high 1 844,42 €, so 0 is inside the interval.
// With two years of history: low -34 318,43 € on 27 Dec, high -31 691,46 €
// (variable spending included); low -33 805,58 €, high -31 555,58 € without.

const _nbsp = ' ';
const _thin = ' ';

Future<AppDatabase> _withBigExpense(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await DemoData.seed(db);
      await DriftTransactionRepository(db).add(
        Transaction(
          id: 'tx-big',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 11, 20),
          amount: const Money(-250000),
          label: 'Voyage',
          source: TransactionSource.manual,
        ),
      );
      return db;
    }))!;

Future<AppDatabase> _history(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      return db;
    }))!;

Future<void> _openCard(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

String _joined(WidgetTester tester, Key key) {
  final finder = find.byKey(key);
  final widget = tester.widget(finder);
  if (widget is Text) return widget.data ?? '';
  final texts = find.descendant(of: finder, matching: find.byType(Text));
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|');
}

Color _negative(WidgetTester tester) =>
    tester.element(find.byType(LineChart)).palette.negative;

/// Presses the curve and slides a finger across it until the tooltip
/// contains [needle]; returns the tooltip text (empty if never reached).
Future<String> _touchUntil(WidgetTester tester, String needle) async {
  final rect = tester.getRect(find.byType(LineChart));
  final gesture = await tester.startGesture(
    Offset(rect.left + 2, rect.center.dy),
  );
  await tester.pump(const Duration(milliseconds: 600));
  var text = '';
  for (var x = 2.0; x < rect.width; x += 2) {
    await gesture.moveTo(Offset(rect.left + x, rect.center.dy));
    await tester.pump(const Duration(milliseconds: 20));
    final tooltip = find.byKey(const Key('balance.tooltip'));
    if (tooltip.evaluate().isEmpty) continue;
    text = _joined(tester, const Key('balance.tooltip'));
    if (text.contains(needle)) break;
  }
  await gesture.up();
  await tester.pump();
  return text;
}

void main() {
  testWidgets('the axis shows the high of the curve rounded, the x axis '
      'shows today, J+10, J+20, J+30, and no 0 when the curve stays above', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openCard(tester);

    // Round graduations (step 1 000 for a 2 250 range), not the raw bounds.
    expect(find.text('3${_thin}000$_nbsp€'), findsOneWidget);
    expect(find.text('4${_thin}000$_nbsp€'), findsOneWidget);
    expect(find.text('4${_thin}344$_nbsp€'), findsNothing);
    expect(find.text('2${_thin}094$_nbsp€'), findsNothing);
    expect(find.text('auj.'), findsOneWidget);
    expect(find.text('7 déc.'), findsOneWidget);
    expect(find.text('17 déc.'), findsOneWidget);
    expect(find.text('27 déc.'), findsOneWidget);
    expect(find.text('0$_nbsp€'), findsNothing);
  });

  testWidgets('no amount is written on the curve for the low point, the '
      'tiles keep the cents', (tester) async {
    await pumpApp(tester);
    await _openCard(tester);

    expect(find.byKey(const Key('balance.lowLabel')), findsNothing);
    expect(find.text('2${_thin}094$_nbsp€'), findsNothing);
    expect(
      _joined(tester, const Key('balance.low')),
      'Point bas · 30 nov.|2${_thin}094,42$_nbsp€',
    );
    expect(
      _joined(tester, const Key('balance.in30')),
      'Dans 30 jours|3${_thin}022,95$_nbsp€',
    );
  });

  testWidgets('touching the day of the rent shows the date, the balance and '
      '"Loyer"', (tester) async {
    await pumpApp(tester);
    await _openCard(tester);

    final tooltip = await _touchUntil(tester, 'Loyer');

    expect(tooltip, contains('2 déc.'));
    expect(tooltip, contains('3${_thin}454,42$_nbsp€'));
    expect(tooltip, contains('Loyer'));
  });

  testWidgets('touching a day without due date shows the date and the '
      'balance only', (tester) async {
    await pumpApp(tester);
    await _openCard(tester);

    final tooltip = await _touchUntil(tester, '9 déc.');

    expect(tooltip, contains('9 déc.'));
    expect(tooltip, contains('3${_thin}076,42$_nbsp€'));
    expect(tooltip, isNot(contains('Loyer')));
  });

  testWidgets(
    'a balance that goes below 0 shows the 0 graduation in the negative '
    'color and the negative low point in its tile',
    (tester) async {
      await pumpApp(tester, database: await _withBigExpense(tester));
      await _openCard(tester);

      final zero = find.text('0$_nbsp€');
      expect(zero, findsOneWidget);
      expect(tester.widget<Text>(zero).style?.color, _negative(tester));
      expect(find.text('1${_thin}000$_nbsp€'), findsOneWidget);
      expect(find.text('1${_thin}844$_nbsp€'), findsNothing);
      expect(find.byKey(const Key('balance.lowLabel')), findsNothing);
      expect(find.text('−406$_nbsp€'), findsNothing);
      expect(
        _joined(tester, const Key('balance.low')),
        'Point bas · 30 nov.|−405,58$_nbsp€',
      );
    },
  );

  testWidgets('turning the variable spending off recomputes the axis and the '
      'low point', (tester) async {
    await pumpApp(tester, database: await _history(tester));
    await _openCard(tester);
    final toggle = find.byKey(const Key('balance.includeVariable'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();

    expect(
      _joined(tester, const Key('balance.low')),
      'Point bas · 27 déc.|−34${_thin}318,43$_nbsp€',
    );
    for (final t in ['−34', '−33', '−32']) {
      expect(find.text('$t${_thin}000$_nbsp€'), findsOneWidget, reason: t);
    }
    expect(find.text('−31${_thin}691$_nbsp€'), findsNothing);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(
      _joined(tester, const Key('balance.low')),
      'Point bas · 30 nov.|−33${_thin}805,58$_nbsp€',
    );
    expect(find.text('−34${_thin}000$_nbsp€'), findsNothing);
    expect(find.text('−33${_thin}000$_nbsp€'), findsOneWidget);
    expect(find.text('−32${_thin}000$_nbsp€'), findsOneWidget);
    expect(find.text('−31${_thin}556$_nbsp€'), findsNothing);
  });
}
