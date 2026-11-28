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

    for (final (offset, matched) in [
      (-3, false),
      (-2, true),
      (0, true),
      (3, true),
      (5, true),
      (6, false),
    ]) {
      test('auto-match window: bank ${offset}d from the entry '
          '=> matched $matched', () {
        final manual = _manual(
          'm1',
          DateTime(2026, 11, 10),
          -2340,
          'Carrefour City',
        );
        final bank = _bank(
          'b1',
          DateTime(2026, 11, 10 + offset),
          -2340,
          'CB CARREFOUR CITY PARIS',
        );

        final result = reconcile(
          bank: [bank],
          manual: [manual],
          rules: const [],
          today: DateTime(2026, 11, 14),
        );

        if (matched) {
          expect(result.autoMatches.single.manual.id, 'm1');
          expect(result.items, isEmpty);
        } else {
          expect(result.autoMatches, isEmpty);
          expect(result.items.single, isA<NewTransactionItem>());
        }
      });
    }

    test('entry on the 10th, bank on the 16th: new transaction', () {
      final result = reconcile(
        bank: [_bank('b1', DateTime(2026, 11, 16), -2340, 'CB CARREFOUR CITY')],
        manual: [
          _manual('m1', DateTime(2026, 11, 10), -2340, 'Carrefour City'),
        ],
        rules: const [],
        today: DateTime(2026, 11, 16),
      );

      expect(result.autoMatches, isEmpty);
      expect(result.items.single, isA<NewTransactionItem>());
    });

    test('the closest date wins when it is alone at that distance', () {
      final result = reconcile(
        bank: [_bank('b1', DateTime(2026, 11, 12), -2340, 'CB CARREFOUR CITY')],
        manual: [
          _manual('m10', DateTime(2026, 11, 10), -2340, 'Carrefour City'),
          _manual('m12', DateTime(2026, 11, 12), -2340, 'Carrefour City'),
        ],
        rules: const [],
        today: DateTime(2026, 11, 14),
      );

      expect(result.autoMatches.single.manual.id, 'm12');
      expect(result.items, isEmpty);
    });

    test('two candidates at the same distance stay a label to link', () {
      final result = reconcile(
        bank: [_bank('b1', DateTime(2026, 11, 12), -2340, 'CB CARREFOUR CITY')],
        manual: [
          _manual('m10', DateTime(2026, 11, 10), -2340, 'Carrefour City'),
          _manual('m14', DateTime(2026, 11, 14), -2340, 'Carrefour City'),
        ],
        rules: const [],
        today: DateTime(2026, 11, 14),
      );

      expect(result.autoMatches, isEmpty);
      final item = result.items.single as LabelToLinkItem;
      expect(item.candidates.map((t) => t.id), unorderedEquals(['m10', 'm14']));
    });

    test('a label to link is offered up to 5 days after the entry', () {
      List<ReconciliationItem> itemsFor(int day) => reconcile(
        bank: [_bank('b1', DateTime(2026, 11, day), -1250, 'CB BOULANGERIE')],
        manual: [_manual('m1', DateTime(2026, 11, 10), -1250, 'Pain')],
        rules: const [],
        today: DateTime(2026, 11, 16),
      ).items;

      expect(itemsFor(15).single, isA<LabelToLinkItem>());
      expect(itemsFor(16).single, isA<NewTransactionItem>());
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

    test('manual entry of the 1st without bank is not missing on the 7th', () {
      final result = reconcile(
        bank: const [],
        manual: [_manual('m1', DateTime(2026, 11, 1), -2500, 'Coiffeur')],
        rules: const [],
        today: DateTime(2026, 11, 7),
      );

      expect(result.items, isEmpty);
      expect(result.autoMatches, isEmpty);
    });

    test('manual entry of the 1st without bank is missing on the 8th', () {
      final result = reconcile(
        bank: const [],
        manual: [_manual('m1', DateTime(2026, 11, 1), -2500, 'Coiffeur')],
        rules: const [],
        today: DateTime(2026, 11, 8),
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
          _manual('m2', DateTime(2026, 11, 20), -2500, 'Coiffeur'),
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

    for (final (manualDay, mismatch) in [
      (27, false), // bank 3 days before the entry
      (26, true), // bank 2 days before the entry
      (19, true), // bank 5 days after the entry
      (18, false), // bank 6 days after the entry
    ]) {
      test('amount mismatch with the entry on the ${manualDay}th: '
          '$mismatch', () {
        final result = reconcile(
          bank: [
            _bank('b1', DateTime(2026, 11, 24), -5400, 'SUMUP *LE PETIT BIS'),
          ],
          manual: [
            _manual('m1', DateTime(2026, 11, manualDay), -4500, 'Le Petit Bis'),
          ],
          rules: const [],
          today: DateTime(2026, 11, 24),
        );

        expect(result.autoMatches, isEmpty);
        if (mismatch) {
          final item = result.items.single as AmountMismatchItem;
          expect(item.bank.reference, 'b1');
          expect(item.manual.id, 'm1');
        } else {
          expect(result.items.single, isA<NewTransactionItem>());
        }
      });
    }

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

    test('opposite movements 3 days apart are a transfer', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 10), -30000, 'VIR SEPA A'),
          _bank(
            'b2',
            DateTime(2026, 11, 13),
            30000,
            'VIR SEPA B',
            accountId: 'acc-savings',
          ),
        ],
        manual: const [],
        rules: const [],
        today: DateTime(2026, 11, 14),
      );

      final item = result.items.single as InternalTransferItem;
      expect(item.outgoing.reference, 'b1');
      expect(item.incoming.reference, 'b2');
    });

    test('exit on the 10th, entry on the 12th is a transfer', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 10), -30000, 'VIR SEPA A'),
          _bank(
            'b2',
            DateTime(2026, 11, 12),
            30000,
            'VIR SEPA B',
            accountId: 'acc-savings',
          ),
        ],
        manual: const [],
        rules: const [],
        today: DateTime(2026, 11, 14),
      );

      expect(result.items.single, isA<InternalTransferItem>());
    });

    test('opposite movements 4 days apart are not a transfer', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 10), -30000, 'VIR SEPA A'),
          _bank(
            'b2',
            DateTime(2026, 11, 14),
            30000,
            'VIR SEPA B',
            accountId: 'acc-savings',
          ),
        ],
        manual: const [],
        rules: const [],
        today: DateTime(2026, 11, 14),
      );

      expect(result.items.whereType<NewTransactionItem>(), hasLength(2));
      expect(result.items, hasLength(2));
    });

    test('the closest leg is paired with the exit', () {
      final result = reconcile(
        bank: [
          _bank('out', DateTime(2026, 11, 10), -30000, 'VIR SEPA A'),
          _bank(
            'far',
            DateTime(2026, 11, 13),
            30000,
            'VIR SEPA B',
            accountId: 'acc-savings',
          ),
          _bank(
            'near',
            DateTime(2026, 11, 11),
            30000,
            'VIR SEPA C',
            accountId: 'acc-savings',
          ),
        ],
        manual: const [],
        rules: const [],
        today: DateTime(2026, 11, 14),
      );

      final transfer = result.items.whereType<InternalTransferItem>().single;
      expect(transfer.incoming.reference, 'near');
      final other = result.items.whereType<NewTransactionItem>().single;
      expect(other.bank.reference, 'far');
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
