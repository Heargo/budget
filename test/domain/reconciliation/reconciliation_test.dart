import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 11, 27);

BankTransaction _bank(
  String ref,
  DateTime date,
  int cents,
  String label, {
  String accountId = 'acc-checking',
}) => BankTransaction(
  reference: ref,
  accountId: accountId,
  bookingDate: date,
  amount: Money(cents),
  rawLabel: label,
);

Transaction _manual(
  String id,
  DateTime date,
  int cents,
  String label, {
  String accountId = 'acc-checking',
  String? categoryId,
}) => Transaction(
  id: id,
  accountId: accountId,
  date: date,
  amount: Money(cents),
  categoryId: categoryId,
  label: label,
  source: TransactionSource.manual,
);

void main() {
  group('normalizeLabel', () {
    test('strips CB prefix, trailing digits and date', () {
      expect(
        normalizeLabel('CB CARREFOUR CITY PARIS 11 26/11'),
        'CARREFOUR CITY PARIS',
      );
    });

    test('uppercases and removes accents and SEPA prefixes', () {
      expect(
        normalizeLabel('PRLV SEPA Électricité de France 123456'),
        'ELECTRICITE DE FRANCE',
      );
      expect(normalizeLabel('VIR SEPA vers Livret A'), 'VERS LIVRET A');
    });
  });

  group('LearnedRule.matches', () {
    const rule = LearnedRule(
      pattern: 'PAYPAL *SPOTIFY*',
      categoryId: 'cat-subscriptions',
    );

    test('matches a label through the wildcard pattern', () {
      expect(rule.matches('PAYPAL *SPOTIFY 26/11'), isTrue);
      expect(rule.matches('PAYPAL *SPOTIFY AB'), isTrue);
    });

    test('does not match another label', () {
      expect(rule.matches('PAYPAL *NETFLIX'), isFalse);
    });
  });

  group('reconcile', () {
    test('auto-matches Carrefour City -23.40 entered and on the bank', () {
      final manual = _manual(
        'm1',
        DateTime(2026, 11, 26),
        -2340,
        'Carrefour City',
      );
      final bank = _bank(
        'b1',
        DateTime(2026, 11, 26),
        -2340,
        'CB CARREFOUR CITY PARIS 11 26/11',
      );

      final result = reconcile(
        bank: [bank],
        manual: [manual],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, hasLength(1));
      expect(result.autoMatches.single.bank.reference, 'b1');
      expect(result.autoMatches.single.manual.id, 'm1');
      expect(result.items, isEmpty);
    });

    test('auto-matches within 3 days, not beyond', () {
      final manual = _manual(
        'm1',
        DateTime(2026, 11, 22),
        -2340,
        'Carrefour City',
      );
      final near = _bank(
        'b1',
        DateTime(2026, 11, 25),
        -2340,
        'CB CARREFOUR CITY PARIS 25/11',
      );
      final far = _bank(
        'b2',
        DateTime(2026, 11, 26),
        -2340,
        'CB CARREFOUR CITY PARIS 26/11',
      );

      expect(
        reconcile(
          bank: [near],
          manual: [manual],
          rules: const [],
          today: _today,
        ).autoMatches,
        hasLength(1),
      );
      expect(
        reconcile(
          bank: [far],
          manual: [manual],
          rules: const [],
          today: _today,
        ).autoMatches,
        isEmpty,
      );
    });

    test('does not match across accounts', () {
      final manual = _manual(
        'm1',
        DateTime(2026, 11, 26),
        -2340,
        'Carrefour City',
        accountId: 'acc-other',
      );
      final bank = _bank(
        'b1',
        DateTime(2026, 11, 26),
        -2340,
        'CB CARREFOUR CITY PARIS 26/11',
      );

      final result = reconcile(
        bank: [bank],
        manual: [manual],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
      expect(result.items.whereType<NewTransactionItem>(), hasLength(1));
    });

    test('bank transaction without candidate is a new transaction', () {
      final result = reconcile(
        bank: [_bank('b1', DateTime(2026, 11, 25), -6700, 'SNCF CONNECT')],
        manual: const [],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
      final item = result.items.single as NewTransactionItem;
      expect(item.bank.reference, 'b1');
      expect(item.suggestedCategoryId, isNull);
    });

    test('new transaction suggests the category of a learned rule', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 25), -1099, 'PAYPAL *SPOTIFY 25/11'),
        ],
        manual: const [],
        rules: const [
          LearnedRule(
            pattern: 'PAYPAL *SPOTIFY*',
            categoryId: 'cat-subscriptions',
          ),
        ],
        today: _today,
      );

      final item = result.items.single as NewTransactionItem;
      expect(item.suggestedCategoryId, 'cat-subscriptions');
    });

    test('same account, date and label but other amount is a mismatch', () {
      final manual = _manual(
        'm1',
        DateTime(2026, 11, 24),
        -4500,
        'Le Petit Bis',
      );
      final bank = _bank(
        'b1',
        DateTime(2026, 11, 24),
        -5400,
        'SUMUP *LE PETIT BIS',
      );

      final result = reconcile(
        bank: [bank],
        manual: [manual],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
      final item = result.items.single as AmountMismatchItem;
      expect(item.bank.amount, const Money(-5400));
      expect(item.manual.amount, const Money(-4500));
    });

    test('same amount and date but different label is a label to link', () {
      final manual = _manual('m1', DateTime(2026, 11, 25), -1250, 'Pain');
      final bank = _bank(
        'b1',
        DateTime(2026, 11, 25),
        -1250,
        'CB BOULANGERIE MARIE 25/11',
      );

      final result = reconcile(
        bank: [bank],
        manual: [manual],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
      final item = result.items.single as LabelToLinkItem;
      expect(item.bank.reference, 'b1');
      expect(item.candidates.map((t) => t.id), ['m1']);
    });

    test('two identical candidates are not auto-matched', () {
      final bank = _bank(
        'b1',
        DateTime(2026, 11, 26),
        -2340,
        'CB CARREFOUR CITY PARIS 26/11',
      );

      final result = reconcile(
        bank: [bank],
        manual: [
          _manual('m1', DateTime(2026, 11, 26), -2340, 'Carrefour City'),
          _manual('m2', DateTime(2026, 11, 26), -2340, 'Carrefour City'),
        ],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
      final item = result.items.single as LabelToLinkItem;
      expect(item.candidates.map((t) => t.id), unorderedEquals(['m1', 'm2']));
    });

    test('a learned rule auto-matches the next Spotify transaction', () {
      final manual = _manual(
        'm1',
        DateTime(2026, 11, 26),
        -1099,
        'Musique',
        categoryId: 'cat-subscriptions',
      );
      final bank = _bank(
        'b1',
        DateTime(2026, 11, 26),
        -1099,
        'PAYPAL *SPOTIFY 26/11',
      );

      final result = reconcile(
        bank: [bank],
        manual: [manual],
        rules: const [
          LearnedRule(
            pattern: 'PAYPAL *SPOTIFY*',
            categoryId: 'cat-subscriptions',
          ),
        ],
        today: _today,
      );

      expect(result.autoMatches, hasLength(1));
      expect(result.autoMatches.single.manual.id, 'm1');
      expect(result.items, isEmpty);
    });

    test('opposite movements the same day on two accounts are a transfer', () {
      final out = _bank(
        'b1',
        DateTime(2026, 11, 26),
        -30000,
        'VIR SEPA VERS LIVRET A',
      );
      final inn = _bank(
        'b2',
        DateTime(2026, 11, 26),
        30000,
        'VIR SEPA DE COMPTE COURANT',
        accountId: 'acc-savings',
      );

      final result = reconcile(
        bank: [out, inn],
        manual: const [],
        rules: const [],
        today: _today,
      );

      expect(result.items, hasLength(1));
      final item = result.items.single as InternalTransferItem;
      expect(item.outgoing.reference, 'b1');
      expect(item.incoming.reference, 'b2');
    });

    test('manual entry without bank is not missing at 4 days', () {
      final result = reconcile(
        bank: const [],
        manual: [_manual('m1', DateTime(2026, 11, 23), -2500, 'Coiffeur')],
        rules: const [],
        today: _today,
      );

      expect(result.items, isEmpty);
      expect(result.autoMatches, isEmpty);
    });

    test('manual entry without bank is missing at 5 days', () {
      final result = reconcile(
        bank: const [],
        manual: [_manual('m1', DateTime(2026, 11, 22), -2500, 'Coiffeur')],
        rules: const [],
        today: _today,
      );

      final item = result.items.single as MissingEntryItem;
      expect(item.manual.id, 'm1');
    });

    test('the five mockup cases give one item of each type', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 25), -6700, 'SNCF CONNECT'),
          _bank('b2', DateTime(2026, 11, 24), -5400, 'SUMUP *LE PETIT BIS'),
          _bank('b3', DateTime(2026, 11, 26), -1099, 'PAYPAL *SPOTIFY 26/11'),
          _bank('b4', DateTime(2026, 11, 26), -30000, 'VIR SEPA VERS LIVRET A'),
          _bank(
            'b5',
            DateTime(2026, 11, 26),
            30000,
            'VIR SEPA DE COMPTE COURANT',
            accountId: 'acc-savings',
          ),
        ],
        manual: [
          _manual('m1', DateTime(2026, 11, 24), -4500, 'Le Petit Bis'),
          _manual('m2', DateTime(2026, 11, 22), -2500, 'Coiffeur'),
        ],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
      expect(result.items.whereType<NewTransactionItem>(), hasLength(2));
      expect(result.items.whereType<AmountMismatchItem>(), hasLength(1));
      expect(result.items.whereType<InternalTransferItem>(), hasLength(1));
      expect(result.items.whereType<MissingEntryItem>(), hasLength(1));
      expect(result.items, hasLength(5));
    });

    test('amount mismatch is detected at 3 days apart', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 24), -5400, 'SUMUP *LE PETIT BIS'),
        ],
        manual: [_manual('m1', DateTime(2026, 11, 21), -4500, 'Le Petit Bis')],
        rules: const [],
        today: DateTime(2026, 11, 24),
      );

      final item = result.items.single as AmountMismatchItem;
      expect(item.bank.reference, 'b1');
      expect(item.manual.id, 'm1');
    });

    test('no amount mismatch at 4 days apart: new transaction', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 24), -5400, 'SUMUP *LE PETIT BIS'),
        ],
        manual: [_manual('m1', DateTime(2026, 11, 20), -4500, 'Le Petit Bis')],
        rules: const [],
        today: DateTime(2026, 11, 24),
      );

      expect(result.autoMatches, isEmpty);
      final item = result.items.single as NewTransactionItem;
      expect(item.bank.reference, 'b1');
    });

    test('rule applies to the normalized label (CB prefix)', () {
      const rules = [
        LearnedRule(pattern: 'PAYPAL *SPOTIFY*', categoryId: 'cat-subs'),
      ];
      final bank = _bank(
        'b1',
        DateTime(2026, 11, 26),
        -1099,
        'CB PAYPAL *SPOTIFY 26/11',
      );

      final matched = reconcile(
        bank: [bank],
        manual: [
          _manual(
            'm1',
            DateTime(2026, 11, 26),
            -1099,
            'Musique',
            categoryId: 'cat-subs',
          ),
        ],
        rules: rules,
        today: _today,
      );
      expect(matched.autoMatches.single.manual.id, 'm1');
      expect(matched.items, isEmpty);

      final unmatched = reconcile(
        bank: [bank],
        manual: const [],
        rules: rules,
        today: _today,
      );
      final item = unmatched.items.single as NewTransactionItem;
      expect(item.suggestedCategoryId, 'cat-subs');
    });

    test('opposite movements on the same account are not a transfer', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 26), -30000, 'VIR SEPA A'),
          _bank('b2', DateTime(2026, 11, 26), 30000, 'VIR SEPA B'),
        ],
        manual: const [],
        rules: const [],
        today: _today,
      );

      expect(result.items.whereType<NewTransactionItem>(), hasLength(2));
      expect(result.items, hasLength(2));
    });

    test('opposite movements one day apart are not a transfer', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 25), -30000, 'VIR SEPA A'),
          _bank(
            'b2',
            DateTime(2026, 11, 26),
            30000,
            'VIR SEPA B',
            accountId: 'acc-savings',
          ),
        ],
        manual: const [],
        rules: const [],
        today: _today,
      );

      expect(result.items.whereType<NewTransactionItem>(), hasLength(2));
      expect(result.items, hasLength(2));
    });

    for (final exactFirst in [true, false]) {
      test(
        'exact bank wins over mismatching one (exact first: $exactFirst)',
        () {
          final exact = _bank(
            'b-exact',
            DateTime(2026, 11, 24),
            -4500,
            'SUMUP *LE PETIT BIS',
          );
          final off = _bank(
            'b-off',
            DateTime(2026, 11, 24),
            -5400,
            'SUMUP *LE PETIT BIS',
          );

          final result = reconcile(
            bank: exactFirst ? [exact, off] : [off, exact],
            manual: [
              _manual('m1', DateTime(2026, 11, 24), -4500, 'Le Petit Bis'),
            ],
            rules: const [],
            today: _today,
          );

          expect(result.autoMatches, hasLength(1));
          expect(result.autoMatches.single.bank.reference, 'b-exact');
          expect(result.autoMatches.single.manual.id, 'm1');
        },
      );
    }
  });
}
