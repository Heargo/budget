import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<Set<String>> _ids(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(
      () => DriftScheduledPaymentRepository(db).watchAll().first,
    ))!.map((p) => p.id).toSet();

Future<ScheduledPayment> _newPayment(
  WidgetTester tester,
  AppDatabase db,
  Set<String> before,
) async {
  final all = (await tester.runAsync(
    () => DriftScheduledPaymentRepository(db).watchAll().first,
  ))!.where((p) => !before.contains(p.id)).toList();
  expect(all, hasLength(1));
  return all.single;
}

Future<void> _openRepeat(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Ajouter une opération'));
  await tester.pumpAndSettle();
}

Future<void> _pickInSheet(WidgetTester tester, String text) async {
  await tester.tap(
    find.descendant(of: find.byType(BottomSheet), matching: find.text(text)),
  );
  await tester.pumpAndSettle();
}

Future<void> _enterAndSave(WidgetTester tester, String amount) async {
  await tester.enterText(find.byKey(const Key('add.amount')), amount);
  await tester.pump();
  await tester.tap(find.text('Enregistrer'));
  await tester.pumpAndSettle();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a repeated transfer schedules a negative transfer payment', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = await _ids(tester, db);
    await _openRepeat(tester);
    await tester.tap(find.text('Virement'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Répétition'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Répétition'));
    await tester.pumpAndSettle();
    await _pickInSheet(tester, 'Chaque mois');
    await _pickInSheet(tester, 'Valider');
    await _enterAndSave(tester, '50');

    final payment = await _newPayment(tester, db, before);
    expect(payment.kind, ScheduledPaymentKind.transfer);
    expect(payment.amount.cents, -5000);
    expect(payment.toAccountId, isNotNull);
    expect(payment.toAccountId, isNot(payment.accountId));
    expect(payment.nextDue, DateTime(2026, 12, 27));
  });

  testWidgets('Après 3 fois keeps the count: 3 occurrences from today', (
    tester,
  ) async {
    final db = await pumpApp(tester);
    final before = await _ids(tester, db);
    await _openRepeat(tester);
    await tester.ensureVisible(find.text('Répétition'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Répétition'));
    await tester.pumpAndSettle();
    await _pickInSheet(tester, 'Tous les X jours…');
    await _pickInSheet(tester, 'Après N fois');
    await tester.tap(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byTooltip('Une de moins'),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tester.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byTooltip('Une de moins'),
        ),
      );
      await tester.pumpAndSettle();
    }
    await _pickInSheet(tester, 'Valider');
    await _enterAndSave(tester, '9,99');

    final payment = await _newPayment(tester, db, before);
    final r = payment.recurrence;
    expect(r.start, DateTime(2026, 11, 27));
    expect(
      [for (var k = 0; k < 4; k++) r.occurrence(k)],
      [
        DateTime(2026, 11, 27),
        DateTime(2026, 12, 7),
        DateTime(2026, 12, 17),
        null,
      ],
    );
    expect(payment.materializedThrough, DateTime(2026, 11, 27));
    expect(payment.nextDue, DateTime(2026, 12, 7));
  });

  testWidgets('À une date stores the chosen end date', (tester) async {
    final db = await pumpApp(tester);
    final before = await _ids(tester, db);
    await _openRepeat(tester);
    await tester.ensureVisible(find.text('Répétition'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Répétition'));
    await tester.pumpAndSettle();
    await _pickInSheet(tester, 'Chaque mois');
    await _pickInSheet(tester, 'À une date');
    await _pickInSheet(tester, 'Valider');
    await _enterAndSave(tester, '9,99');

    final payment = await _newPayment(tester, db, before);
    final r = payment.recurrence;
    expect(r.occurrence(12), DateTime(2027, 11, 27));
    expect(r.occurrence(13), isNull);
    expect(payment.nextDue, DateTime(2026, 12, 27));
  });

  testWidgets('a monthly started on 31 Jan keeps its anchor: 28 Feb, 31 Mar', (
    tester,
  ) async {
    final db = (await tester.runAsync(demoDatabase))!;
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(
            FixedClock(DateTime(2027, 1, 31, 10)),
          ),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();
    final before = await _ids(tester, db);
    await _openRepeat(tester);
    await tester.ensureVisible(find.text('Répétition'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Répétition'));
    await tester.pumpAndSettle();
    await _pickInSheet(tester, 'Chaque mois');
    await _pickInSheet(tester, 'Valider');
    await _enterAndSave(tester, '9,99');

    final payment = await _newPayment(tester, db, before);
    final r = payment.recurrence;
    expect(r.start, DateTime(2027, 1, 31));
    expect(r.occurrence(1), DateTime(2027, 2, 28));
    expect(r.occurrence(2), DateTime(2027, 3, 31));
    expect(payment.nextDue, DateTime(2027, 2, 28));
  });
}
