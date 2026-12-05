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
        final result = reconcile(
          bank: [
            _bank(
              'b1',
              DateTime(2026, 11, 10 + offset),
              -2340,
              'CB CARREFOUR CITY PARIS',
            ),
          ],
          manual: [
            _manual('m1', DateTime(2026, 11, 10), -2340, 'Carrefour City'),
          ],
          rules: const [],
          today: DateTime(2026, 11, 14),
        );

        expect(result.autoMatches.map((m) => m.manual.id), [if (matched) 'm1']);
      });
    }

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
    });

    test('two candidates at the same distance are not matched', () {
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
    });

    test('same amount and date but another label is not matched', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 24), -1099, 'CB PAYPAL *SPOTIFY'),
        ],
        manual: [_manual('m1', DateTime(2026, 11, 24), -1099, 'Musique')],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
    });

    test('same label but another amount is not matched', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 25), -5400, 'CB SUMUP *LE PETIT BIS'),
        ],
        manual: [_manual('m1', DateTime(2026, 11, 25), -4500, 'Le Petit Bis')],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
    });

    test('does not match across accounts', () {
      final result = reconcile(
        bank: [
          _bank(
            'b1',
            DateTime(2026, 11, 26),
            -2340,
            'CB CARREFOUR CITY PARIS 26/11',
          ),
        ],
        manual: [
          _manual(
            'm1',
            DateTime(2026, 11, 26),
            -2340,
            'Carrefour City',
            accountId: 'acc-other',
          ),
        ],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
    });

    test('two identical candidates are not auto-matched', () {
      final result = reconcile(
        bank: [
          _bank(
            'b1',
            DateTime(2026, 11, 26),
            -2340,
            'CB CARREFOUR CITY PARIS 26/11',
          ),
        ],
        manual: [
          _manual('m1', DateTime(2026, 11, 26), -2340, 'Carrefour City'),
          _manual('m2', DateTime(2026, 11, 26), -2340, 'Carrefour City'),
        ],
        rules: const [],
        today: _today,
      );

      expect(result.autoMatches, isEmpty);
    });

    test('a learned rule auto-matches the next Spotify transaction', () {
      final result = reconcile(
        bank: [
          _bank('b1', DateTime(2026, 11, 26), -1099, 'PAYPAL *SPOTIFY 26/11'),
        ],
        manual: [
          _manual(
            'm1',
            DateTime(2026, 11, 26),
            -1099,
            'Musique',
            categoryId: 'cat-subscriptions',
          ),
        ],
        rules: const [
          LearnedRule(
            pattern: 'PAYPAL *SPOTIFY*',
            categoryId: 'cat-subscriptions',
          ),
        ],
        today: _today,
      );

      expect(result.autoMatches.single.manual.id, 'm1');
    });

    test('rule applies to the normalized label (CB prefix)', () {
      final result = reconcile(
        bank: [
          _bank(
            'b1',
            DateTime(2026, 11, 26),
            -1099,
            'CB PAYPAL *SPOTIFY 26/11',
          ),
        ],
        manual: [
          _manual(
            'm1',
            DateTime(2026, 11, 26),
            -1099,
            'Musique',
            categoryId: 'cat-subs',
          ),
        ],
        rules: const [
          LearnedRule(pattern: 'PAYPAL *SPOTIFY*', categoryId: 'cat-subs'),
        ],
        today: _today,
      );

      expect(result.autoMatches.single.manual.id, 'm1');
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
