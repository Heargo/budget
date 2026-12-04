import 'dart:ui' show Size;

import 'package:budget/data/db/database.dart';
import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import '../test/helpers/bank_link_setup.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Opérations → Carrefour City → carte banque, la date se change '
      'librement, le montant reste fixé', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(() => linkDemoToBank(db));
    await pumpApp(tester, database: db);

    await tester.tap(find.byKey(const Key('home.operations.all')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Carrefour City'));
    await tester.pumpAndSettle();

    expect(find.text('Validée par la banque'), findsOneWidget);
    expect(find.text(carrefourRawLabel), findsOneWidget);
    expect(find.textContaining('Réf. $carrefourRef'), findsOneWidget);
    expect(find.textContaining('(+2 j)'), findsOneWidget);

    await tester.tap(find.byKey(const Key('add.date')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpAndSettle();

    expect(find.text("Modifier l'opération"), findsNothing);
    final TransactionRow row = (await tester.runAsync(
      () => (db.select(
        db.transactions,
      )..where((t) => t.id.equals('tx-09'))).getSingle(),
    ))!;
    expect(row.date, DateTime(2026, 11, 20));
    expect(row.amount, -2340);
  });
}
