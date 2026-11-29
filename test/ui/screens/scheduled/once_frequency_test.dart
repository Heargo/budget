import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;

import '../../../helpers/pump_app.dart';

Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _pumpWithOneOff(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  await tester.runAsync(
    () => DriftScheduledPaymentRepository(db).upsert(
      ScheduledPayment(
        id: 'sp-once',
        accountId: DemoData.currentAccountId,
        amount: const Money(-12000),
        label: 'Cadeau',
        kind: ScheduledPaymentKind.bill,
        recurrence: Recurrence(
          start: DateTime(2026, 12, 15),
          interval: const Interval(1, IntervalUnit.month),
          end: const RecurrenceEnd.count(1),
        ),
      ),
    ),
  );
  await pumpApp(tester, database: db);
  await _settle(tester);
  await tester.tap(find.byTooltip('Comptes'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the Programmés section of Comptes says "une fois" for a '
      'one-occurrence payment', (tester) async {
    await _pumpWithOneOff(tester);

    final row = find.byKey(const Key('scheduled.sp-once'));
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: row, matching: find.text('Prélèvement · une fois')),
      findsOneWidget,
    );
  });

  testWidgets('the Paiements programmés screen says "une fois" for it', (
    tester,
  ) async {
    await _pumpWithOneOff(tester);
    final all = find.byKey(const Key('scheduled.all'));
    await tester.ensureVisible(all);
    await tester.pumpAndSettle();
    await tester.tap(all);
    await tester.pumpAndSettle();

    final row = find.byKey(const Key('scheduledList.row.sp-once'));
    expect(row, findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('Prélèvement · une fois')),
      findsOneWidget,
    );
    expect(find.descendant(of: row, matching: find.text('15')), findsOneWidget);
    expect(
      find.descendant(of: row, matching: find.text('déc.')),
      findsOneWidget,
    );
  });
}
