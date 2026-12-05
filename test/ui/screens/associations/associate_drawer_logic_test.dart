import 'package:budget/domain/model/category.dart';
import 'package:budget/domain/model/color_ref.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:budget/ui/screens/associations/associate_drawer_logic.dart';
import 'package:flutter_test/flutter_test.dart';

BankTransaction _bank(
  String ref,
  DateTime date,
  int cents, {
  String label = 'PAYPAL *SPOTIFY 35314',
}) => BankTransaction(
  reference: ref,
  accountId: 'acc-current',
  bookingDate: date,
  amount: Money(cents),
  rawLabel: label,
);

Transaction _entry(
  String id,
  DateTime date,
  int cents, {
  String? bankReference,
  String label = 'Op',
}) => Transaction(
  id: id,
  accountId: 'acc-current',
  date: date,
  amount: Money(cents),
  label: label,
  source: bankReference == null
      ? TransactionSource.manual
      : TransactionSource.matched,
  bankReference: bankReference,
);

Category _cat(String id, String name, CategoryType type) => Category(
  id: id,
  type: type,
  name: name,
  iconId: 'dots',
  colorRef: const ColorRef.palette(0),
  archived: false,
);

final _spotify = _bank('k2', DateTime(2026, 11, 27), -1099);

void main() {
  group('autoLink', () {
    test('retains the entry of the same amount closest in date', () {
      final r = autoLink(_spotify, [
        _entry('far', DateTime(2026, 11, 24), -1099),
        _entry('near', DateTime(2026, 11, 26), -1099),
        _entry('other', DateTime(2026, 11, 27), -1000),
      ]);
      expect(r.kind, AutoLinkKind.candidate);
      expect(r.candidate?.id, 'near');
      expect(r.linkedElsewhere, isFalse);
    });

    test('on a tie, the most recent entry wins', () {
      final r = autoLink(_spotify, [
        _entry('before', DateTime(2026, 11, 24), -1099),
        _entry('after', DateTime(2026, 11, 30), -1099),
      ]);
      expect(r.candidate?.id, 'after');
    });

    test('reaches the previous month', () {
      final basicFit = _bank('k13', DateTime(2026, 11, 2), -2990);
      final r = autoLink(basicFit, [
        _entry('gym', DateTime(2026, 10, 31), -2990),
      ]);
      expect(r.candidate?.id, 'gym');
    });

    test('nothing at 4 days or with another amount: no candidate', () {
      final r = autoLink(_spotify, [
        _entry('late', DateTime(2026, 11, 23), -1099),
        _entry('diff', DateTime(2026, 11, 27), -1098),
      ]);
      expect(r.kind, AutoLinkKind.none);
      expect(r.candidate, isNull);
    });

    test('a candidate linked to another transaction is flagged', () {
      final r = autoLink(_spotify, [
        _entry('e', DateTime(2026, 11, 26), -1099, bankReference: 'k99'),
      ]);
      expect(r.kind, AutoLinkKind.candidate);
      expect(r.candidate?.id, 'e');
      expect(r.linkedElsewhere, isTrue);
    });

    test('a candidate already linked to this transaction is the end', () {
      final r = autoLink(_spotify, [
        _entry('e', DateTime(2026, 11, 26), -1099, bankReference: 'k2'),
      ]);
      expect(r.kind, AutoLinkKind.alreadyLinked);
    });
  });

  group('dayShift', () {
    test('entry date minus bank date, in days', () {
      expect(dayShift(DateTime(2026, 11, 27), DateTime(2026, 11, 27)), 0);
      expect(dayShift(DateTime(2026, 11, 25), DateTime(2026, 11, 27)), -2);
      expect(dayShift(DateTime(2026, 11, 30), DateTime(2026, 11, 27)), 3);
      expect(dayShift(DateTime(2026, 10, 31), DateTime(2026, 11, 2)), -2);
    });
  });

  group('proposedCategoryFor', () {
    final categories = [
      _cat('cat-subscriptions', 'Abonnements', CategoryType.expense),
      _cat('cat-misc', 'Divers', CategoryType.expense),
      _cat('cat-salary', 'Salaire', CategoryType.income),
      _cat('cat-other-income', 'Autre revenu', CategoryType.income),
    ];

    test('a matching learned rule gives its category and its pattern', () {
      final r = proposedCategoryFor(_spotify, const [
        LearnedRule(
          pattern: 'PAYPAL *SPOTIFY*',
          categoryId: 'cat-subscriptions',
        ),
      ], categories);
      expect(r.category?.id, 'cat-subscriptions');
      expect(r.origin, CategoryOrigin.rule);
      expect(r.pattern, 'PAYPAL *SPOTIFY*');
    });

    test('without a rule an expense falls back to Divers', () {
      final r = proposedCategoryFor(_spotify, const [], categories);
      expect(r.category?.id, 'cat-misc');
      expect(r.origin, CategoryOrigin.fallback);
    });

    test('without a rule an income falls back to Autre revenu', () {
      final r = proposedCategoryFor(
        _bank('k6', DateTime(2026, 11, 25), 1850, label: 'VIR CPAM'),
        const [],
        categories,
      );
      expect(r.category?.id, 'cat-other-income');
      expect(r.origin, CategoryOrigin.fallback);
    });
  });

  group('buildPickList', () {
    final bank = _bank(
      'k4',
      DateTime(2026, 11, 26),
      -5400,
      label: 'CB SUMUP *LE PETIT BIS',
    );
    final entries = [
      _entry('old', DateTime(2026, 10, 3), -1000, label: 'Old'),
      _entry(
        'bistro',
        DateTime(2026, 11, 26),
        -4500,
        label: 'Le Petit Bistrot',
      ),
      _entry(
        'same',
        DateTime(2026, 11, 20),
        -5400,
        bankReference: 'k-other',
        label: 'Same',
      ),
      _entry(
        'here',
        DateTime(2026, 11, 20),
        -5400,
        bankReference: 'k4',
        label: 'Here',
      ),
      _entry('today', DateTime(2026, 11, 27), -420, label: 'Boulangerie'),
    ];
    final banks = [
      bank,
      _bank('k-other', DateTime(2026, 11, 20), -5400, label: 'CB OTHER'),
    ];

    test('all entries, newest day first, grouped by day', () {
      final list = buildPickList(
        bank: bank,
        entries: entries,
        bankTransactions: banks,
      );
      expect(list.days.map((d) => d.day).toList(), [
        DateTime(2026, 11, 27),
        DateTime(2026, 11, 26),
        DateTime(2026, 11, 20),
        DateTime(2026, 10, 3),
      ]);
      expect(list.days[2].rows.map((r) => r.entry.id).toSet(), {
        'same',
        'here',
      });
    });

    test('same amount, linked label and linked-here flags', () {
      final list = buildPickList(
        bank: bank,
        entries: entries,
        bankTransactions: banks,
      );
      final rows = {
        for (final d in list.days)
          for (final r in d.rows) r.entry.id: r,
      };
      expect(rows['bistro']!.sameAmount, isFalse);
      expect(rows['bistro']!.linkedBankLabel, isNull);
      expect(rows['same']!.sameAmount, isTrue);
      expect(rows['same']!.linkedBankLabel, 'CB OTHER');
      expect(rows['same']!.linkedHere, isFalse);
      expect(rows['here']!.sameAmount, isTrue);
      expect(rows['here']!.linkedHere, isTrue);
    });

    test('the nearest day to the bank date', () {
      expect(
        buildPickList(
          bank: bank,
          entries: entries,
          bankTransactions: banks,
        ).nearestDay,
        DateTime(2026, 11, 26),
      );
      final basicFit = _bank('k13', DateTime(2026, 11, 2), -2990);
      final list = buildPickList(
        bank: basicFit,
        entries: [
          _entry('gym', DateTime(2026, 10, 31), -2990),
          _entry('later', DateTime(2026, 11, 5), -100),
        ],
        bankTransactions: [basicFit],
      );
      expect(list.nearestDay, DateTime(2026, 10, 31));
    });
  });
}
