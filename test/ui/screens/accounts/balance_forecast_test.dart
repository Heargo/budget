import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

/// Demo data plus two years of history: variable spending and annual habits.
Future<AppDatabase> _historyDatabase(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      return db;
    }))!;

Future<void> _openAccounts(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

Future<void> _show(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

String _text(WidgetTester tester, String key) {
  final texts = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(Text),
  );
  return [for (final w in tester.widgetList<Text>(texts)) w.data ?? '']
      .join('|');
}

void main() {
  testWidgets('the current account shows the card "Solde prévu · Compte '
      'courant" with its 27 nov. to 27 déc. axis and the two tiles', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAccounts(tester);

    expect(find.text('Solde prévu · Compte courant'), findsOneWidget);
    expect(find.text('27 nov.'), findsOneWidget);
    expect(find.text('27 déc.'), findsOneWidget);
    expect(find.text('Dans 30 jours'), findsOneWidget);
    expect(find.textContaining('Point bas · '), findsOneWidget);
  });

  testWidgets('the switch "Inclure les dépenses variables estimées '
      '(X €/jour)" is on, and turning it off changes the 30-day balance', (
    tester,
  ) async {
    await pumpApp(tester, database: await _historyDatabase(tester));
    await _openAccounts(tester);
    final toggle = find.byKey(const Key('balance.includeVariable'));
    expect(toggle, findsOneWidget);
    await _show(tester, toggle);

    expect(
      find.textContaining('Inclure les dépenses variables estimées ('),
      findsOneWidget,
    );
    expect(find.textContaining('€/jour)'), findsOneWidget);
    expect(tester.widget<Switch>(toggle).value, isTrue);
    final before = _text(tester, 'balance.in30');
    expect(before, contains('€'));

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(toggle).value, isFalse);
    final after = _text(tester, 'balance.in30');
    expect(after, contains('€'));
    expect(after, isNot(before));
  });

  testWidgets('selecting Livret A changes the card title and the list', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openAccounts(tester);
    expect(find.text('Programmés · Compte courant'), findsOneWidget);

    await tester.tap(find.text('Livret A'));
    await tester.pumpAndSettle();

    expect(find.text('Solde prévu · Livret A'), findsOneWidget);
    expect(find.text('Solde prévu · Compte courant'), findsNothing);
    expect(find.text('Programmés · Livret A'), findsOneWidget);
    expect(find.text('Programmés · Compte courant'), findsNothing);
    expect(find.byKey(const Key('scheduled.sp-12')), findsOneWidget);
    expect(find.byKey(const Key('scheduled.sp-01')), findsNothing);
  });

  testWidgets('the Anniversaire habit appears in the scheduled list as '
      '"Habitude annuelle · vue en 2024 et 2025"', (tester) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(tester, database: await _historyDatabase(tester));
    await _openAccounts(tester);

    final habit = find.byKey(const Key('habit.cat:cat-restaurants@12'));
    expect(habit, findsOneWidget);

    expect(
      find.descendant(of: habit, matching: find.text('Anniversaire')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: habit,
        matching: find.text('Habitude annuelle · vue en 2024 et 2025'),
      ),
      findsOneWidget,
    );
  });
}
