import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_annual_habit_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Black Friday is a habit of the current account: its row in the scheduled
// section of Comptes is Key('habit.<key>').
const _row = Key('habit.cat:cat-misc@11');

Future<AppDatabase> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    return db;
  }))!;
  await pumpApp(tester, database: db);
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(_row));
  await tester.pumpAndSettle();
  return db;
}

void main() {
  testWidgets('swiping a habit left asks for confirmation; cancelling keeps '
      'it', (tester) async {
    final db = await _pump(tester);

    await tester.drag(find.byKey(_row), const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette habitude ?'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(find.byKey(_row), findsOneWidget);
    expect(
      await tester.runAsync<Set<String>>(
        () => DriftAnnualHabitRepository(db).deleted(),
      ),
      isEmpty,
    );
  });

  testWidgets('confirming removes the habit from Comptes, stores it as '
      'deleted and offers to undo', (tester) async {
    final db = await _pump(tester);

    await tester.drag(find.byKey(_row), const Offset(-700, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(_row), findsNothing);
    expect(find.text('Habitude supprimée'), findsOneWidget);
    expect(
      await tester.runAsync<Set<String>>(
        () => DriftAnnualHabitRepository(db).deleted(),
      ),
      {'cat:cat-misc@11'},
    );
  });
}
