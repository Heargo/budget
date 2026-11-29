import 'package:budget/data/db/database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _openCourses(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Courses'));
  await tester.pumpAndSettle();
}

Finder get _nameField => find.widgetWithText(TextField, 'Nom');
Finder get _budgetField => find.widgetWithText(TextField, 'Budget mensuel');

Future<CategoryRow> _courses(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(
      () => (db.select(
        db.categories,
      )..where((c) => c.id.equals('cat-groceries'))).getSingle(),
    ))!;

void main() {
  testWidgets('touching Courses opens the sheet prefilled', (tester) async {
    await pumpApp(tester);
    await _openCourses(tester);

    expect(tester.widget<TextField>(_nameField).controller!.text, 'Courses');
    expect(tester.widget<TextField>(_budgetField).controller!.text, '650,00');
    expect(find.text('Archiver'), findsOneWidget);
  });

  testWidgets('budget 650 -> 700,50 shows on the home card', (tester) async {
    final db = await pumpApp(tester);
    await _openCourses(tester);

    await tester.enterText(_budgetField, '700,50');
    await tester.pump();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect((await _courses(tester, db)).monthlyBudget, 70050);
    await tester.tap(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();
    expect(find.text('sur 2\u202f500,50\u00a0€ de budget'), findsOneWidget);
  });

  testWidgets('changing the type of Courses is refused with a message', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    await _openCourses(tester);

    await tester.tap(find.text('Revenu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('toast')), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect((await _courses(tester, db)).type, 'expense');
  });

  testWidgets('Archiver removes Courses from the Ajout grid', (tester) async {
    final db = await pumpApp(tester);
    await _openCourses(tester);

    await tester.tap(find.text('Archiver'));
    await tester.pumpAndSettle();

    expect((await _courses(tester, db)).archived, isTrue);
    await tester.tap(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    expect(find.text('Courses'), findsNothing);
    expect(find.text('Restaurants'), findsOneWidget);
  });
}
