import 'package:budget/application/gap_review.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/gap_review_setup.dart';

Future<GapReviewState> open(GapHarness h) {
  h.container.listen(gapReviewProvider(gapAccount), (_, _) {});
  return h.container.read(gapReviewProvider(gapAccount).future);
}

GapReviewNotifier notifier(GapHarness h) =>
    h.container.read(gapReviewProvider(gapAccount).notifier);

Future<GapReviewState> current(GapHarness h) =>
    h.container.read(gapReviewProvider(gapAccount).future);

Future<Transaction?> entryOf(GapHarness h, String id) =>
    h.container.read(transactionRepositoryProvider).getById(id);

Future<List<Transaction>> allEntries(GapHarness h) => h.container
    .read(transactionRepositoryProvider)
    .watchAll(accountId: gapAccount)
    .first;

void main() {
  group('candidates of the review state', () {
    test('entries: every entry of the account, matched, paired and out of '
        'the period, but no adjustment', () async {
      final h = await gapHarness(
        extraEntries: [
          Transaction(
            id: 'adj',
            accountId: gapAccount,
            date: DateTime(2026, 11, 27),
            amount: const Money(-4500),
            label: 'Ajustement de solde',
            source: TransactionSource.adjustment,
          ),
        ],
      );
      final state = await open(h);

      final ids = state.entries.map((e) => e.id).toSet();
      expect(
        ids,
        containsAll([
          'a1', // validated by the bank
          'a4', // pointed
          'a8', // to confirm
          'a5', // absent
          'a9', // pending
          'a11', // validated, before the period
          'e-before', // free, before the period
        ]),
      );
      expect(ids, isNot(contains('adj')));
    });

    test('bank: the known transactions and the fetched ones, even outside '
        'the period', () async {
      final h = await gapHarness();
      final old = gapBank('b-old', DateTime(2026, 9, 12), -1234, 'CB ANCIEN');
      await h.container.read(bankSyncRepositoryProvider).importNew([old]);

      final state = await open(h);

      final refs = state.bank.map((b) => b.reference).toSet();
      expect(refs, containsAll(['b1', 'b4', 'b7', 'b8', 'b-old']));
    });
  });

  group('linking to an already linked line', () {
    test('entry validated by the bank: it loses its link, the old bank '
        'transaction is missing again, the gap is recomputed', () async {
      final h = await gapHarness();
      await open(h);

      // a2 (Loyer, validated by b2) is associated to b8 (6,80 missing).
      await notifier(h).link(mockupEntry('a2'), mockupBankTx('b8'));
      final state = await current(h);

      final a2 = await entryOf(h, 'a2');
      expect(a2?.bankReference, 'b8');
      expect(a2?.source, TransactionSource.matched);
      expect(a2?.amount, const Money(-680));
      expect(state.review.confirmed.map((p) => p.entry.id), contains('a2'));
      expect(
        state.review.missingInApp.map((m) => m.bank.reference),
        containsAll(['b2', 'b9']),
      );
      expect(
        state.review.missingInApp.map((m) => m.bank.reference),
        isNot(contains('b8')),
      );
      expect(state.appBalance, const Money(303182));
      expect(state.breakdown.gap, const Money(96780));
      expect(state.breakdown.missing, const Money(97160));
      expect(state.breakdown.beforePeriod, const Money(4500));
    });

    test('bank transaction validated by another entry: that entry loses '
        'its bankReference and is manual again', () async {
      final h = await gapHarness();
      await open(h);

      // a5 (Kebab, absent) is associated to b1, validated with a1 (Salaire).
      await notifier(h).link(mockupEntry('a5'), mockupBankTx('b1'));
      final state = await current(h);

      final a1 = await entryOf(h, 'a1');
      expect(a1?.bankReference, isNull);
      expect(a1?.source, TransactionSource.manual);
      expect(a1?.amount, const Money(265000));
      final a5 = await entryOf(h, 'a5');
      expect(a5?.bankReference, 'b1');
      expect(a5?.source, TransactionSource.matched);
      expect(a5?.amount, const Money(265000));
      expect(state.review.absentFromBank.map((e) => e.id), contains('a1'));
    });

    test('bank transaction in a pointed pair: the old entry becomes absent '
        'and the old pair is not made again', () async {
      final h = await gapHarness();
      await open(h);

      // a5 (Kebab, absent) is associated to b6, pointed with a7 (Carrefour).
      await notifier(h).link(mockupEntry('a5'), mockupBankTx('b6'));
      final state = await current(h);

      expect(
        state.review.pointed.map((p) => p.entry.id),
        isNot(contains('a7')),
      );
      expect(state.review.absentFromBank.map((e) => e.id), contains('a7'));
      expect(state.review.confirmed.map((p) => p.entry.id), contains('a5'));
      final a7 = await entryOf(h, 'a7');
      expect(a7?.bankReference, isNull);
      expect(a7?.source, TransactionSource.manual);
    });

    test('never two entries with the same bankReference', () async {
      final h = await gapHarness();
      await open(h);

      await notifier(h).link(mockupEntry('a5'), mockupBankTx('b1'));
      await notifier(h).link(mockupEntry('a2'), mockupBankTx('b8'));
      await notifier(h).link(mockupEntry('a9'), mockupBankTx('b2'));

      final refs = [
        for (final e in await allEntries(h))
          if (e.bankReference != null) e.bankReference,
      ];
      expect(refs.toSet(), hasLength(refs.length));
      expect(refs, unorderedEquals(['b1', 'b8', 'b2', 'b3', 'b12', 'b13']));
    });

    test('associating to a free line does not undo any link', () async {
      final h = await gapHarness();
      await open(h);

      await notifier(h).link(mockupEntry('a5'), mockupBankTx('b8'));

      final a1 = await entryOf(h, 'a1');
      expect(a1?.bankReference, 'b1');
      expect(a1?.source, TransactionSource.matched);
      final a5 = await entryOf(h, 'a5');
      expect(a5?.bankReference, 'b8');
    });
  });
}
