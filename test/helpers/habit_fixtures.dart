import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';

/// Adds an uncategorized yearly expense to the current account in 2024 and
/// 2025 (same label, so it forms a habit of its own, [label] normalized).
Future<void> addYearlyExpense(
  AppDatabase db, {
  required String id,
  required String label,
  required int month,
  required (int, int) days,
  required (int, int) cents,
}) async {
  final repo = DriftTransactionRepository(db);
  for (final (year, day, amount) in [
    (2024, days.$1, cents.$1),
    (2025, days.$2, cents.$2),
  ]) {
    await repo.add(
      Transaction(
        id: '$id-$year',
        accountId: DemoData.currentAccountId,
        date: DateTime(year, month, day),
        amount: Money(-amount),
        label: label,
        source: TransactionSource.bank,
      ),
    );
  }
}

/// Two small yearly habits on top of `seedDemoWithHistory`, both below the
/// 50 EUR visibility threshold of the Season tab but above the 30 EUR floor:
/// 'Fleurs maman' (38 and 42 EUR, estimate 40 EUR, key
/// `label:fleurs maman@5`) and 'Timbres fiscaux' (30 and 36 EUR, estimate
/// 33 EUR, key `label:timbres fiscaux@9`).
///
/// With [november] a third one, 'Chocolats' (35 and 45 EUR, estimate 40 EUR,
/// key `label:chocolats@11`, around 29 to 30 November), still ahead of
/// 2026-11-27: it adds 40 EUR to the November forecast.
Future<void> addSmallHabits(AppDatabase db, {bool november = false}) async {
  await addYearlyExpense(
    db,
    id: 'extra-flowers',
    label: 'Fleurs maman',
    month: 5,
    days: (10, 11),
    cents: (3800, 4200),
  );
  await addYearlyExpense(
    db,
    id: 'extra-stamps',
    label: 'Timbres fiscaux',
    month: 9,
    days: (20, 19),
    cents: (3000, 3600),
  );
  if (november) {
    await addYearlyExpense(
      db,
      id: 'extra-chocolate',
      label: 'Chocolats',
      month: 11,
      days: (29, 30),
      cents: (3500, 4500),
    );
  }
}
