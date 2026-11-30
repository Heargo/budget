import 'dart:ui' show Size;

import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter/widgets.dart' show Key, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Accueil → + → 12,50 Restaurants → suggestion Pizza Nonna → '
      'Enregistrer → le libellé est à l\'accueil', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await demoDatabase();
    addTearDown(db.close);
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final repo = DriftTransactionRepository(db);
    for (final day in [6, 13, 20]) {
      await repo.add(
        Transaction(
          id: 'hist-$day',
          accountId: DemoData.currentAccountId,
          date: DateTime(2026, 3, day),
          amount: const Money(-1800),
          categoryId: 'cat-restaurants',
          label: 'Pizza Nonna',
          source: TransactionSource.manual,
        ),
      );
    }
    await pumpApp(tester, database: db);
    expect(find.text('Pizza Nonna'), findsNothing);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('add.amount')), '12,50');
    await tester.pump();
    await tester.tap(find.text('Restaurants'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add.labelSuggestion.Pizza Nonna')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsNothing);
    expect(find.text('Pizza Nonna'), findsWidgets);
  });
}
