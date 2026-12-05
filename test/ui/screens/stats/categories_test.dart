import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_category_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

/// Demo data (November: Logement 890,00 €, Courses 526,90 €, ...) plus an
/// October housing expense of 800,00 € and a November expense of 12,00 € on a
/// category without budget.
Future<AppDatabase> _database(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final db = AppDatabase(NativeDatabase.memory());
      await DemoData.seed(db);
      await DriftCategoryRepository(db).upsert(
        const Category(
          id: 'cat-gifts',
          type: CategoryType.expense,
          name: 'Cadeaux',
          iconId: 'dots',
          colorRef: ColorRef.palette(9),
          archived: false,
        ),
      );
      final transactions = DriftTransactionRepository(db);
      await transactions.add(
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
      await transactions.add(
        Transaction(
          id: 'nov-gifts',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 11, 20),
          amount: const Money(-1200),
          categoryId: 'cat-gifts',
          label: 'Cadeau',
          source: TransactionSource.manual,
        ),
      );
      return db;
    }))!;

Future<void> _openCategories(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Catégories'));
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

Future<void> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpApp(tester, database: await _database(tester));
}

void main() {
  testWidgets('the Catégories tab shows the donut and its legend', (
    tester,
  ) async {
    await _pump(tester);
    await _openCategories(tester);

    expect(find.byKey(const Key('stats.categories.donut')), findsOneWidget);
    expect(find.byKey(const Key('stats.categories.legend')), findsOneWidget);
    expect(_text(tester, 'stats.categories.legend'), contains('Logement'));
    expect(
      _text(tester, 'stats.categories.legend'),
      matches(RegExp(r'Logement.*\d+\s?%')),
    );
  });

  testWidgets('the list starts with Logement, then Courses', (tester) async {
    await _pump(tester);
    await _openCategories(tester);

    final housing = find.byKey(const Key('stats.categories.row.cat-housing'));
    final groceries = find.byKey(
      const Key('stats.categories.row.cat-groceries'),
    );
    expect(housing, findsOneWidget);
    expect(groceries, findsOneWidget);
    expect(
      tester.getTopLeft(housing).dy,
      lessThan(tester.getTopLeft(groceries).dy),
    );
    expect(
      _text(tester, 'stats.categories.row.cat-housing'),
      contains('Logement'),
    );
    expect(
      _text(tester, 'stats.categories.row.cat-housing'),
      matches(RegExp(r'890,00\s?€')),
    );
  });

  testWidgets('a row shows its budget and what is left', (tester) async {
    await _pump(tester);
    await _openCategories(tester);

    expect(
      _text(tester, 'stats.categories.row.cat-housing'),
      matches(RegExp(r'Budget 900,00\s?€ · reste 10,00\s?€')),
    );
    expect(
      _text(tester, 'stats.categories.row.cat-groceries'),
      matches(RegExp(r'Budget 650,00\s?€ · reste 123,10\s?€')),
    );
  });

  testWidgets('a category without budget says "Pas de budget"', (tester) async {
    await _pump(tester);
    await _openCategories(tester);

    expect(
      _text(tester, 'stats.categories.row.cat-gifts'),
      contains('Pas de budget'),
    );
    expect(
      _text(tester, 'stats.categories.row.cat-gifts'),
      isNot(contains('reste')),
    );
  });

  testWidgets('the gap badge compares with the previous month', (tester) async {
    await _pump(tester);
    await _openCategories(tester);

    // 890,00 € vs 800,00 € in October: +11 %.
    expect(
      _text(tester, 'stats.categories.delta.cat-housing'),
      matches(RegExp(r'\+11\s?%')),
    );
  });

  testWidgets('"Tout voir" on the home screen opens the Catégories tab', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.byKey(const Key('home.carousel.dot.1')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tout voir'));
    await tester.pumpAndSettle();

    expect(find.text('Statistiques'), findsWidgets);
    expect(find.byKey(const Key('stats.categories.donut')), findsOneWidget);
    expect(
      find.byKey(const Key('stats.categories.row.cat-housing')),
      findsOneWidget,
    );
  });
}
