import 'package:budget/domain/forecast/annual_habits.dart';
import 'package:budget/domain/forecast/spending_classification.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:flutter_test/flutter_test.dart';

// Expected public API (domain, pure Dart):
//   enum SpendingClass { scheduled, habit, variable }
//   Map<String, SpendingClass> classifySpending(
//     List<Transaction> history,
//     List<ScheduledPayment> scheduled,
//     Set<String> disabledHabits,   // AnnualHabit.key of the switched-off ones
//     DateTime today,
//   )
//   -> keyed by Transaction.id; only past expenses (amount < 0, no transferId,
//      date <= today) are keyed; income, transfers and future operations are
//      absent.
//   List<AnnualHabit> detectAnnualHabits(
//     List<Transaction> history, DateTime today,
//     {List<ScheduledPayment> scheduled = const []})

final today = DateTime(2026, 11, 27);

Transaction tx(
  String id,
  DateTime date,
  int cents, {
  String account = 'a',
  String? categoryId,
  String label = 'x',
  String? scheduledPaymentId,
  String? transferId,
}) => Transaction(
  id: id,
  accountId: account,
  date: date,
  amount: Money(cents),
  categoryId: categoryId,
  label: label,
  source: TransactionSource.bank,
  scheduledPaymentId: scheduledPaymentId,
  transferId: transferId,
);

ScheduledPayment rent({
  String account = 'a',
  int cents = -89000,
  RecurrencePreset preset = RecurrencePreset.monthly,
  DateTime? start,
}) => ScheduledPayment(
  id: 'sp-rent',
  accountId: account,
  amount: Money(cents),
  categoryId: 'cat-housing',
  label: 'Loyer',
  kind: ScheduledPaymentKind.bill,
  recurrence: preset.toRecurrence(start: start ?? DateTime(2026, 12, 2)),
);

/// Gifts of ~420 EUR at the end of December, in 2024 and 2025.
List<Transaction> gifts() => [
  tx(
    'g24',
    DateTime(2024, 12, 28),
    -40000,
    categoryId: 'cat-gifts',
    label: 'Cadeaux',
  ),
  tx(
    'g25',
    DateTime(2025, 12, 29),
    -44000,
    categoryId: 'cat-gifts',
    label: 'Cadeaux',
  ),
];

/// One expense of [cents] on day 10 of each of [months] (1-12) of [years].
List<Transaction> monthly(
  String category,
  List<int> months,
  List<int> years,
  int cents,
) => [
  for (final y in years)
    for (final m in months)
      tx('$category-$y-$m', DateTime(y, m, 10), -cents, categoryId: category),
];

void main() {
  group('detectAnnualHabits (tightened)', () {
    test('keeps gifts of about 420 EUR at the end of December', () {
      final habits = detectAnnualHabits(gifts(), today);
      expect(habits, hasLength(1));
      expect(habits.single.categoryId, 'cat-gifts');
      expect(habits.single.window.month, 12);
      expect(habits.single.estimate, const Money(42000));
    });

    test('a category present every month for three years is no habit', () {
      final groceries = monthly(
        'cat-groceries',
        [for (var m = 1; m <= 12; m++) m],
        [2024, 2025, 2026],
        6000,
      );
      expect(detectAnnualHabits(groceries, today), isEmpty);
    });

    test('a group with spending in 6 of the last 12 months is regular: no '
        'habit', () {
      // January to June of 2025 and 2026: 6 months inside November 2025 -
      // October 2026.
      final h = monthly('cat-sport', [1, 2, 3, 4, 5, 6], [2025, 2026], 6000);
      expect(detectAnnualHabits(h, today), isEmpty);
    });

    test('a group with spending in only 5 of the last 12 months is not '
        'regular: one habit per recurring window', () {
      final h = monthly('cat-sport', [1, 2, 3, 4, 5], [2025, 2026], 6000);
      expect(detectAnnualHabits(h, today), hasLength(5));
    });

    test('an uncategorized label present every month is regular too', () {
      final h = [
        for (final y in [2025, 2026])
          for (var m = 1; m <= 6; m++)
            tx('$y-$m', DateTime(y, m, 10), -6000, label: 'Boulangerie  '),
      ];
      expect(detectAnnualHabits(h, today), isEmpty);
    });

    test('the mean per occurrence must be at least 30 EUR', () {
      List<Transaction> yearly(int cents) => [
        tx('a', DateTime(2024, 6, 10), -cents, label: 'Fête'),
        tx('b', DateTime(2025, 6, 11), -cents, label: 'Fête'),
      ];
      expect(detectAnnualHabits(yearly(1200), today), isEmpty);
      expect(detectAnnualHabits(yearly(2999), today), isEmpty);
      expect(detectAnnualHabits(yearly(3000), today), hasLength(1));
    });

    test('expenses matching a scheduled payment are ignored: a yearly '
        'subscription imported without its id is no habit', () {
      final history = [
        tx(
          's24',
          DateTime(2024, 12, 10),
          -6000,
          label: 'Abo annuel',
          categoryId: 'cat-subs',
        ),
        tx(
          's25',
          DateTime(2025, 12, 11),
          -6000,
          label: 'Abo annuel',
          categoryId: 'cat-subs',
        ),
      ];
      final subscription = ScheduledPayment(
        id: 'sp-sub',
        accountId: 'a',
        amount: const Money(-6000),
        categoryId: 'cat-subs',
        label: 'Abo annuel',
        kind: ScheduledPaymentKind.subscription,
        recurrence: RecurrencePreset.yearly.toRecurrence(
          start: DateTime(2026, 12, 10),
        ),
      );
      // Without the scheduled payment it would be a habit...
      expect(detectAnnualHabits(history, today), hasLength(1));
      // ...with it, the imported operations are the payment's occurrences.
      expect(
        detectAnnualHabits(history, today, scheduled: [subscription]),
        isEmpty,
      );
    });
  });

  group('regular group counts scheduled expenses too', () {
    // Electricity: a monthly direct debit attached to a scheduled payment,
    // plus two settlement bills a year at different amounts.
    final directDebit = ScheduledPayment(
      id: 'sp-elec',
      accountId: 'a',
      amount: const Money(-8000),
      categoryId: 'cat-elec',
      label: 'Electricité',
      kind: ScheduledPaymentKind.bill,
      recurrence: RecurrencePreset.monthly.toRecurrence(
        start: DateTime(2026, 12, 5),
      ),
    );
    List<Transaction> electricity() => [
      for (final (y, last) in [(2025, 12), (2026, 10)])
        for (var m = 1; m <= last; m++)
          tx(
            'dd-$y-$m',
            DateTime(y, m, 5),
            -8000,
            categoryId: 'cat-elec',
            label: 'Electricité',
            scheduledPaymentId: 'sp-elec',
          ),
      tx('r1', DateTime(2025, 3, 20), -12000, categoryId: 'cat-elec'),
      tx('r2', DateTime(2026, 3, 22), -15500, categoryId: 'cat-elec'),
      tx('r3', DateTime(2025, 9, 18), -9000, categoryId: 'cat-elec'),
      tx('r4', DateTime(2026, 9, 19), -11000, categoryId: 'cat-elec'),
    ];

    test('the monthly scheduled debit makes the category regular: the '
        'settlement bills are no habit', () {
      expect(
        detectAnnualHabits(electricity(), today, scheduled: [directDebit]),
        isEmpty,
      );
    });

    test('the settlement bills stay variable, the debits scheduled', () {
      final r = classifySpending(electricity(), [directDebit], const {}, today);
      expect(r['r1'], SpendingClass.variable);
      expect(r['r4'], SpendingClass.variable);
      expect(r['dd-2026-3'], SpendingClass.scheduled);
    });
  });

  group('classifySpending', () {
    test('an operation carrying a scheduledPaymentId is scheduled', () {
      final t = tx('t', DateTime(2026, 9, 14), -1234, scheduledPaymentId: 'sp');
      expect(classifySpending([t], const [], const {}, today), {
        't': SpendingClass.scheduled,
      });
    });

    test('an imported operation on an occurrence of a scheduled payment '
        '(same account, amount, label) is scheduled, even before the payment '
        'was created', () {
      // Recurrence starts 2026-12-02 monthly; extended backwards it falls on
      // the 2nd of every month. March 3rd is one day off.
      final t = tx(
        'march',
        DateTime(2026, 3, 3),
        -89000,
        categoryId: 'cat-housing',
        label: 'Loyer',
      );
      expect(classifySpending([t], [rent()], const {}, today), {
        'march': SpendingClass.scheduled,
      });
    });

    test('the same category is enough when the label differs', () {
      final t = tx(
        'prlv',
        DateTime(2026, 3, 2),
        -89000,
        categoryId: 'cat-housing',
        label: 'PRLV SEPA AGENCE DUPONT 0326',
      );
      expect(
        classifySpending([t], [rent()], const {}, today)['prlv'],
        (SpendingClass.scheduled),
      );
    });

    test('a close label is enough without a category', () {
      final t = tx('lbl', DateTime(2026, 3, 2), -89000, label: 'PRLV LOYER');
      expect(
        classifySpending([t], [rent()], const {}, today)['lbl'],
        (SpendingClass.scheduled),
      );
    });

    test('the amount may differ by 1 EUR, not 2', () {
      final near = tx(
        'near',
        DateTime(2026, 3, 2),
        -89100,
        categoryId: 'cat-housing',
        label: 'Loyer',
      );
      final far = tx(
        'far',
        DateTime(2026, 4, 2),
        -89200,
        categoryId: 'cat-housing',
        label: 'Loyer',
      );
      final r = classifySpending([near, far], [rent()], const {}, today);
      expect(r['near'], SpendingClass.scheduled);
      expect(r['far'], SpendingClass.variable);
    });

    test('the date may be 3 days off an occurrence, not 4', () {
      final within = tx(
        'in',
        DateTime(2026, 3, 5),
        -89000,
        categoryId: 'cat-housing',
        label: 'Loyer',
      );
      final outside = tx(
        'out',
        DateTime(2026, 4, 6),
        -89000,
        categoryId: 'cat-housing',
        label: 'Loyer',
      );
      final r = classifySpending([within, outside], [rent()], const {}, today);
      expect(r['in'], SpendingClass.scheduled);
      expect(r['out'], SpendingClass.variable);
    });

    test('another account is not a match', () {
      final t = tx(
        'joint',
        DateTime(2026, 3, 2),
        -89000,
        account: 'b',
        categoryId: 'cat-housing',
        label: 'Loyer',
      );
      expect(
        classifySpending([t], [rent()], const {}, today)['joint'],
        (SpendingClass.variable),
      );
    });

    test('same amount and date but neither a close label nor the same '
        'category is not a match', () {
      final t = tx(
        'other',
        DateTime(2026, 3, 2),
        -89000,
        categoryId: 'cat-travel',
        label: 'Billet de train',
      );
      expect(
        classifySpending([t], [rent()], const {}, today)['other'],
        (SpendingClass.variable),
      );
    });

    test('an operation of a habit group is a habit; another operation of '
        'the same category outside its window stays variable', () {
      final history = [
        ...gifts(),
        tx(
          'g-march',
          DateTime(2025, 3, 15),
          -5000,
          categoryId: 'cat-gifts',
          label: 'Cadeaux',
        ),
      ];
      final r = classifySpending(history, const [], const {}, today);
      expect(r['g24'], SpendingClass.habit);
      expect(r['g25'], SpendingClass.habit);
      expect(r['g-march'], SpendingClass.variable);
    });

    test('a disabled habit falls back to variable', () {
      final key = detectAnnualHabits(gifts(), today).single.key;
      final r = classifySpending(gifts(), const [], {key}, today);
      expect(r, {'g24': SpendingClass.variable, 'g25': SpendingClass.variable});
    });

    test('a regular category is variable, never a habit', () {
      final groceries = monthly(
        'cat-groceries',
        [for (var m = 1; m <= 12; m++) m],
        [2024, 2025, 2026],
        6000,
      ).where((t) => t.date.isBefore(today)).toList();
      final r = classifySpending(groceries, const [], const {}, today);
      expect(r, hasLength(groceries.length));
      expect(r.values.toSet(), {SpendingClass.variable});
    });

    test('a scheduled operation never forms a habit, and is classified '
        'scheduled rather than habit', () {
      final history = [
        tx('s24', DateTime(2024, 12, 10), -6000, label: 'Abo annuel'),
        tx('s25', DateTime(2025, 12, 11), -6000, label: 'Abo annuel'),
      ];
      final sub = ScheduledPayment(
        id: 'sp-sub',
        accountId: 'a',
        amount: const Money(-6000),
        label: 'Abo annuel',
        kind: ScheduledPaymentKind.subscription,
        recurrence: RecurrencePreset.yearly.toRecurrence(
          start: DateTime(2026, 12, 10),
        ),
      );
      expect(classifySpending(history, [sub], const {}, today), {
        's24': SpendingClass.scheduled,
        's25': SpendingClass.scheduled,
      });
    });

    test('every past expense gets exactly one class; income, transfers and '
        'future operations are left out', () {
      final history = [
        ...gifts(),
        tx('plain', DateTime(2026, 10, 3), -1500, label: 'Café'),
        tx('rent', DateTime(2026, 10, 2), -89000, label: 'Loyer'),
        tx('salary', DateTime(2026, 10, 1), 240000, label: 'Salaire'),
        tx('tr', DateTime(2026, 10, 5), -30000, transferId: 'T1'),
        tx('future', DateTime(2026, 12, 5), -1000, label: 'Futur'),
      ];
      final r = classifySpending(history, [rent()], const {}, today);
      expect(r, {
        'g24': SpendingClass.habit,
        'g25': SpendingClass.habit,
        'plain': SpendingClass.variable,
        'rent': SpendingClass.scheduled,
      });
    });
  });
}
