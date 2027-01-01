import 'package:budget/application/navigation.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Documented test contract for the Trend tab:
//  - bar of a month: Key('stats.trend.bar.<yyyy-mm>') (6 bars, June to
//    November 2026), its label text is a descendant of the bar's column,
//    found by Key('stats.trend.label.<yyyy-mm>').
//  - budget line: Key('stats.trend.budgetLine').
//  - the explanation card is titled with the l10n forecast question.
//  - StatsTab gains `trend`; in the French UI it is the tab "Tendance".

Future<void> _pump(WidgetTester tester, {Locale? locale}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    return db;
  }))!;
  await pumpApp(tester, database: db, locale: locale ?? const Locale('fr'));
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

String _label(WidgetTester tester, String month) {
  final text = find.descendant(
    of: find.byKey(Key('stats.trend.label.$month')),
    matching: find.byType(Text),
  );
  return tester.widget<Text>(text.first).data ?? '';
}

const _months = [
  '2026-06',
  '2026-07',
  '2026-08',
  '2026-09',
  '2026-10',
  '2026-11',
];

void main() {
  testWidgets('Trend tab shows 6 bars, the budget line and the forecast card', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tendance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tendance'));
    await _settle(tester);

    for (final m in _months) {
      expect(find.byKey(Key('stats.trend.bar.$m')), findsOneWidget, reason: m);
    }
    expect(find.byKey(const Key('stats.trend.bar.2026-05')), findsNothing);
    expect(find.byKey(const Key('stats.trend.budgetLine')), findsOneWidget);
    expect(find.text('Comment est calculée la prévision ?'), findsOneWidget);
  });

  testWidgets('month labels are French', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tendance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tendance'));
    await _settle(tester);

    expect(
      [for (final m in _months) _label(tester, m)],
      ['Juin', 'Juil.', 'Août', 'Sept.', 'Oct.', 'Nov.'],
    );
  });

  testWidgets('month labels are English', (tester) async {
    await _pump(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Statistics'));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
    );
    container.read(statsTabProvider.notifier).select(StatsTab.trend);
    await _settle(tester);

    expect(
      [for (final m in _months) _label(tester, m)],
      ['Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov'],
    );
  });
}
