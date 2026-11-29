import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_annual_habit_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/habit_fixtures.dart';
import '../../../helpers/pump_app.dart';

// Contract: trash button Key('habit.<key>.delete') on every habit row of the
// Season tab (visible or folded), rows are Dismissibles
// (Key('stats.season.habit.<key>')), confirmation "Supprimer cette habitude ?"
// (buttons "Supprimer" / "Annuler"), then a top toast Key('toast')
// "Habitude supprimée" with Key('toast.action') "Annuler". Row Key('stats.season.deletedHabits') "N habitudes supprimées"
// opens a sheet with Key('habit.<key>.restore') buttons.
const _blackFriday = 'cat:cat-misc@11';
const _row = Key('stats.season.habit.$_blackFriday');
const _delete = Key('habit.$_blackFriday.delete');
const _restore = Key('habit.$_blackFriday.restore');
const _deletedRow = Key('stats.season.deletedHabits');

Future<AppDatabase> _pump(
  WidgetTester tester, {
  bool smallHabits = false,
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(() async {
    final db = AppDatabase(NativeDatabase.memory());
    await seedDemoWithHistory(db);
    if (smallHabits) await addSmallHabits(db);
    return db;
  }))!;
  await pumpApp(tester, database: db, locale: locale);
  return db;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 500)),
  );
  await tester.pumpAndSettle();
}

Future<void> _openSeason(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Saison'));
  await _settle(tester);
}

Future<void> _confirmDelete(WidgetTester tester) async {
  await tester.tap(find.byKey(_delete));
  await tester.pumpAndSettle();
  expect(find.text('Supprimer cette habitude ?'), findsOneWidget);
  await tester.tap(find.text('Supprimer'));
  await _settle(tester);
}

void main() {
  testWidgets('every habit row has a 48 dp trash button with its tooltip', (
    tester,
  ) async {
    await _pump(tester);
    await _openSeason(tester);

    final button = find.byKey(_delete);
    expect(button, findsOneWidget);
    expect(find.byTooltip('Supprimer l\'habitude'), findsNWidgets(5));
    final size = tester.getSize(button);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(find.byKey(_deletedRow), findsNothing);
  });

  testWidgets('the trash button asks for confirmation; cancelling keeps the '
      'habit', (tester) async {
    final db = await _pump(tester);
    await _openSeason(tester);

    await tester.tap(find.byKey(_delete));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette habitude ?'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(find.byKey(_row), findsOneWidget);
    expect(find.text('Habitude supprimée'), findsNothing);
    final deleted = await tester.runAsync<Set<String>>(
      () => DriftAnnualHabitRepository(db).deleted(),
    );
    expect(deleted, isEmpty);
  });

  testWidgets('confirming deletes: the row goes, a message offers to undo, '
      'the forecast on the home drops', (tester) async {
    await _pump(tester);
    await tester.tap(find.byTooltip('Accueil'));
    await _settle(tester);
    expect(find.text('2 320,88 €'), findsOneWidget);

    await _openSeason(tester);
    await _confirmDelete(tester);

    expect(find.byKey(_row), findsNothing);
    expect(find.text('Black Friday'), findsNothing);
    final toast = find.byKey(const Key('toast'));
    expect(
      find.descendant(of: toast, matching: find.text('Habitude supprimée')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('toast.action')),
        matching: find.text('Annuler'),
      ),
      findsOneWidget,
    );
    // At the top of the screen (view is 4000 dp tall), not at the bottom.
    expect(tester.getTopLeft(toast).dy, lessThan(100));
    expect(find.byType(SnackBar), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(_deletedRow),
        matching: find.text('1 habitude supprimée'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Accueil'));
    await _settle(tester);
    // Same figure as disabling Black Friday.
    expect(find.text('2 212,98 €'), findsOneWidget);
  });

  testWidgets('swiping a habit row to the left deletes it after '
      'confirmation', (tester) async {
    await _pump(tester);
    await _openSeason(tester);

    await tester.drag(find.byKey(_row), const Offset(-700, 0));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer cette habitude ?'), findsOneWidget);
    await tester.tap(find.text('Supprimer'));
    await _settle(tester);

    expect(find.byKey(_row), findsNothing);
    expect(find.text('Habitude supprimée'), findsOneWidget);
  });

  testWidgets('"Annuler" in the message brings back an enabled habit '
      'enabled', (tester) async {
    await _pump(tester);
    await _openSeason(tester);
    await _confirmDelete(tester);

    await tester.tap(find.byKey(const Key('toast.action')));
    await _settle(tester);

    final sw = find.byKey(const Key('stats.season.habit.$_blackFriday.switch'));
    expect(sw, findsOneWidget);
    expect(tester.widget<Switch>(sw).value, isTrue);
    expect(find.byKey(_deletedRow), findsNothing);
    expect(find.byKey(const Key('toast')), findsNothing);
  });

  testWidgets('"Annuler" in the message brings back a disabled habit '
      'disabled', (tester) async {
    await _pump(tester);
    await _openSeason(tester);
    final sw = find.byKey(const Key('stats.season.habit.$_blackFriday.switch'));
    await tester.tap(sw);
    await _settle(tester);
    expect(tester.widget<Switch>(sw).value, isFalse);

    await _confirmDelete(tester);
    await tester.tap(find.byKey(const Key('toast.action')));
    await _settle(tester);

    expect(
      find.byKey(const Key('stats.season.habit.$_blackFriday.switch')),
      findsOneWidget,
    );
    expect(tester.widget<Switch>(sw).value, isFalse);
  });

  testWidgets('the deleted-habits sheet restores a habit, enabled', (
    tester,
  ) async {
    await _pump(tester);
    await _openSeason(tester);
    await _confirmDelete(tester);

    await tester.ensureVisible(find.byKey(_deletedRow));
    await tester.tap(find.byKey(_deletedRow));
    await tester.pumpAndSettle();
    expect(find.text('Black Friday'), findsOneWidget);
    expect(find.text('Restaurer'), findsOneWidget);
    await tester.tap(find.byKey(_restore));
    await _settle(tester);

    // Close the sheet if it is still open.
    if (find.byKey(_restore).evaluate().isNotEmpty) {
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(_deletedRow), findsNothing);
    final sw = find.byKey(const Key('stats.season.habit.$_blackFriday.switch'));
    expect(sw, findsOneWidget);
    expect(tester.widget<Switch>(sw).value, isTrue);
  });

  testWidgets('the count is plural with several deleted habits', (
    tester,
  ) async {
    await _pump(tester);
    await _openSeason(tester);
    await _confirmDelete(tester);
    await tester.tap(find.byKey(const Key('habit.cat:cat-misc@1.delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await _settle(tester);

    expect(
      find.descendant(
        of: find.byKey(_deletedRow),
        matching: find.text('2 habitudes supprimées'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a folded habit can be deleted too', (tester) async {
    await _pump(tester, smallHabits: true);
    await _openSeason(tester);
    final more = find.byKey(const Key('stats.season.moreHabits'));
    await tester.ensureVisible(more);
    await tester.tap(more);
    await tester.pumpAndSettle();

    const flowers = 'label:fleurs maman@5';
    final trash = find.byKey(const Key('habit.$flowers.delete'));
    await tester.ensureVisible(trash);
    await tester.tap(trash);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supprimer'));
    await _settle(tester);

    expect(find.text('Fleurs maman'), findsNothing);
    expect(find.byKey(_deletedRow), findsOneWidget);
  });

  testWidgets('labels are in English too', (tester) async {
    await _pump(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Statistics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Season'));
    await _settle(tester);

    expect(find.byTooltip('Delete habit'), findsNWidgets(5));
    await tester.tap(find.byKey(_delete));
    await tester.pumpAndSettle();
    expect(find.text('Delete this habit?'), findsOneWidget);
    await tester.tap(find.text('Delete'));
    await _settle(tester);

    expect(find.text('Habit deleted'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(_deletedRow),
        matching: find.text('1 deleted habit'),
      ),
      findsOneWidget,
    );
  });
}
