import 'package:budget/data/db/database.dart';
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

Future<void> _openOperations(
  WidgetTester tester, {
  String? homeAccount,
  Future<void> Function(DriftScheduledPaymentRepository repo)? prepare,
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final AppDatabase db = (await tester.runAsync(demoDatabase))!;
  if (prepare != null) {
    await tester.runAsync(() => prepare(DriftScheduledPaymentRepository(db)));
  }
  await pumpApp(tester, database: db);
  await _settle(tester);
  if (homeAccount != null) {
    await tester.tap(find.text(homeAccount).first);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.byKey(const Key('home.operations.all')));
  await _settle(tester);
}

final _upcoming = find.byKey(const Key('operations.upcoming'));

void main() {
  testWidgets('the joint account has two upcoming operations: the line says '
      '2 opérations à venir', (tester) async {
    await _openOperations(tester, homeAccount: 'Joint');

    expect(_upcoming, findsOneWidget);
    expect(
      find.descendant(
        of: _upcoming,
        matching: find.text('2 opérations à venir'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a one-off payment on 15 Dec adds one: 3 opérations à venir', (
    tester,
  ) async {
    await _openOperations(
      tester,
      homeAccount: 'Joint',
      prepare: (repo) => repo.upsert(
        ScheduledPayment(
          id: 'sp-once',
          accountId: DemoData.jointAccountId,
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

    expect(
      find.descendant(
        of: _upcoming,
        matching: find.text('3 opérations à venir'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a paused payment is not counted', (tester) async {
    await _openOperations(
      tester,
      homeAccount: 'Joint',
      prepare: (repo) async {
        final all = await repo.getAll();
        await repo.upsert(
          all.firstWhere((p) => p.id == 'sp-10').copyWith(active: false),
        );
      },
    );

    expect(
      find.descendant(
        of: _upcoming,
        matching: find.text('1 opération à venir'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping the line opens the Paiements programmés screen', (
    tester,
  ) async {
    await _openOperations(tester, homeAccount: 'Joint');

    await tester.tap(_upcoming);
    await tester.pumpAndSettle();

    expect(find.text('Paiements programmés'), findsOneWidget);
    expect(find.byKey(const Key('scheduledList.row.sp-10')), findsOneWidget);
  });
}
