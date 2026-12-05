import '../../domain/model/transaction.dart';
import '../../domain/model/transaction_source.dart';
import '../../domain/money.dart';
import '../db/database.dart';
import '../repositories/drift_transaction_repository.dart';
import 'demo_data.dart';

/// Seasonal coefficients of the mockup (January to December).
const _coefficients = [
  1.12,
  1.18,
  0.95,
  0.97,
  0.98,
  1.02,
  1.22,
  1.28,
  1.08,
  0.96,
  1.06,
  1.34,
];

/// Monthly spending, in cents, of a month whose coefficient is 1.
const _baseMonthCents = 100000;

/// (label, account, category, month, day per year 2024 and 2025, cents per year)
const _habits = [
  (
    'Black Friday',
    DemoData.currentAccountId,
    'misc',
    11,
    (29, 28),
    (11500, 12500),
  ),
  (
    'Anniversaire',
    DemoData.currentAccountId,
    'restaurants',
    12,
    (14, 14),
    (5800, 6200),
  ),
  (
    'Cadeaux de Noël',
    DemoData.currentAccountId,
    'leisure',
    12,
    (10, 20),
    (40000, 44000),
  ),
  (
    'Soldes d\'hiver',
    DemoData.currentAccountId,
    'misc',
    1,
    (14, 16),
    (17000, 19000),
  ),
  (
    'Vacances d\'hiver',
    DemoData.jointAccountId,
    'leisure',
    2,
    (10, 12),
    (63000, 67000),
  ),
];

/// [DemoData.seed] plus two years of deterministic history (January 2024 to
/// October 2026) that reproduces the mockup's seasonality and its five yearly
/// habits. Kept apart so tests that need an empty history stay unchanged.
Future<void> seedDemoWithHistory(AppDatabase db) async {
  await DemoData.seed(db);
  final transactions = DriftTransactionRepository(db);

  Future<void> add(
    String id,
    String account,
    DateTime date,
    int cents,
    String? category,
    String label,
  ) => transactions.add(
    Transaction(
      id: id,
      accountId: account,
      date: date,
      amount: Money(-cents),
      categoryId: category == null ? null : 'cat-$category',
      label: label,
      source: TransactionSource.bank,
    ),
  );

  for (var year = 2024; year <= 2026; year++) {
    for (var month = 1; month <= 12; month++) {
      if (year == 2026 && month > 10) break;
      var habitCents = 0;
      if (year < 2026) {
        for (final (label, account, category, m, days, amounts) in _habits) {
          if (m != month) continue;
          final first = year == 2024;
          final cents = first ? amounts.$1 : amounts.$2;
          habitCents += cents;
          await add(
            'hist-$year-$month-${label.hashCode}',
            account,
            DateTime(year, month, first ? days.$1 : days.$2),
            cents,
            category,
            label,
          );
        }
      }
      // Uncategorized, uniquely labelled: spreads the month's total without
      // forming a habit of its own.
      // October 2026 already holds the mockup's Salle de sport (29,90 €).
      final seeded = year == 2026 && month == 10 ? 2990 : 0;
      final rest =
          (_baseMonthCents * _coefficients[month - 1]).round() - habitCents;
      const parts = 4;
      for (var i = 0; i < parts; i++) {
        // The first share absorbs what the month already holds.
        final share = rest ~/ parts + (i == 0 ? rest % parts - seeded : 0);
        await add(
          'hist-$year-$month-v$i',
          DemoData.currentAccountId,
          DateTime(year, month, 4 + 7 * i),
          share,
          null,
          'Dépenses $year-$month #$i',
        );
      }
    }
  }
}
