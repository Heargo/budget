import 'package:budget/application/gap_review.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/gap_review_setup.dart';

/// Opens the review of the current account and waits for its first state.
Future<GapReviewState> open(GapHarness h) {
  h.container.listen(gapReviewProvider(gapAccount), (_, _) {});
  return h.container.read(gapReviewProvider(gapAccount).future);
}

GapReviewNotifier notifier(GapHarness h) =>
    h.container.read(gapReviewProvider(gapAccount).notifier);

Future<GapReviewState> current(GapHarness h) =>
    h.container.read(gapReviewProvider(gapAccount).future);

Future<List<ReconciliationItem>> openItems(GapHarness h) =>
    h.container.read(bankSyncRepositoryProvider).watchOpenItems().first;

void main() {
  group('loading the period', () {
    test(
      'asks the bank from the 1st of the month and breaks the gap down',
      () async {
        final h = await gapHarness();
        final state = await open(h);

        expect(h.source.requests, hasLength(1));
        expect(h.source.requests.single.accountId, gapAccount);
        expect(h.source.requests.single.from, DateTime(2026, 11, 1));
        expect(h.source.requests.single.to.year, 2026);
        expect(h.source.requests.single.to.month, 11);
        expect(h.source.requests.single.to.day, 27);

        expect(state.from, DateTime(2026, 11, 1));
        expect(state.toleranceDays, 7);
        expect(state.appBalance, const Money(214862));
        expect(state.bankBalance, const Money(206402));
        expect(state.breakdown.gap, const Money(8460));
        expect(state.breakdown.missing, const Money(8840));
        expect(state.breakdown.absent, const Money(-950));
        expect(state.breakdown.pending, const Money(-3930));
        expect(state.breakdown.beforePeriod, const Money(4500));
        expect(state.breakdown.isExplained, isFalse);
        expect(state.review.confirmed, hasLength(3));
        expect(
          state.review.pointed.map((p) => p.entry.id),
          unorderedEquals(['a4', 'a6', 'a7']),
        );
        expect(state.review.toConfirm.map((p) => p.entry.id), ['a8']);
      },
    );

    test('nothing is written until the user acts', () async {
      final h = await gapHarness();
      await open(h);
      expect(await h.db.select(h.db.bankTransactions).get(), isEmpty);
      expect(await openItems(h), isEmpty);
    });

    test(
      'a bank transaction ignored at sync is one missing line, marked ignored',
      () async {
        final h = await gapHarness();
        final sync = h.container.read(bankSyncRepositoryProvider);
        final b9 = mockupBankTx('b9');
        await sync.importNew([b9]);
        await sync.settle(b9, ignored: true);

        final state = await open(h);

        expect(
          state.review.missingInApp.where((m) => m.bank.reference == 'b9'),
          hasLength(1),
        );
        expect(state.ignoredReferences, {'b9'});
        expect(state.breakdown.missing, const Money(8840));
        expect(await bankStatus(h.db, 'b9'), 'ignored');
      },
    );

    test(
      'an expired bank access is a typed error and writes nothing',
      () async {
        final h = await gapHarness(expired: true);
        h.container.listen(gapReviewProvider(gapAccount), (_, _) {});

        await expectLater(
          h.container.read(gapReviewProvider(gapAccount).future),
          throwsA(isA<BankAuthExpired>()),
        );
        expect(
          h.container.read(gapReviewProvider(gapAccount)).hasError,
          isTrue,
        );
        expect(await h.db.select(h.db.bankTransactions).get(), isEmpty);
        expect(await openItems(h), isEmpty);
        expect(await balanceOf(h.container, gapAccount), const Money(214862));
      },
    );
  });

  group('period and tolerance', () {
    test('going back one month asks the bank from 1 October', () async {
      final h = await gapHarness();
      await open(h);

      await notifier(h).goBackOneMonth();
      final state = await current(h);

      expect(h.source.requests, hasLength(2));
      expect(h.source.requests.last.from, DateTime(2026, 10, 1));
      expect(state.from, DateTime(2026, 10, 1));
      expect(state.breakdown.beforePeriod, const Money(0));
      expect(state.breakdown.missing, const Money(13340));
      expect(state.review.confirmed, hasLength(5));
    });

    test(
      'canGoBack turns false once the bank returns nothing earlier',
      () async {
        final h = await gapHarness();
        await open(h);

        await notifier(h).goBackOneMonth();
        expect((await current(h)).canGoBack, isTrue);

        await notifier(h).goBackOneMonth();
        final state = await current(h);
        expect(state.from, DateTime(2026, 9, 1));
        expect(state.canGoBack, isFalse);
      },
    );

    test('a tolerance of 3 days leaves Amazon, 4 days away, missing', () async {
      final h = await gapHarness();
      await open(h);

      await notifier(h).setTolerance(3);
      final state = await current(h);

      expect(state.toleranceDays, 3);
      expect(
        state.review.pointed.map((p) => p.entry.id),
        isNot(contains('a4')),
      );
      expect(
        state.review.missingInApp.map((m) => m.bank.reference),
        contains('b4'),
      );
      expect(state.review.absentFromBank.map((e) => e.id), contains('a4'));
    });
  });

  group('pairs', () {
    test('confirm links the entry to the bank transaction', () async {
      final h = await gapHarness();
      final state = await open(h);
      final pair = state.review.toConfirm.single;

      await notifier(h).confirm(pair.entry, pair.bank);

      final entry = await h.container
          .read(transactionRepositoryProvider)
          .getById('a8');
      expect(entry?.source, TransactionSource.matched);
      expect(entry?.bankReference, 'b7');
      expect(entry?.amount, const Money(-1450));
      expect(await bankStatus(h.db, 'b7'), 'done');
      final after = await current(h);
      expect(after.review.toConfirm, isEmpty);
      expect(after.review.confirmed, hasLength(4));
    });

    test('reject proposes the pair no more and writes nothing', () async {
      final h = await gapHarness();
      final state = await open(h);
      final pair = state.review.toConfirm.single;

      await notifier(h).reject(pair.entry, pair.bank);

      final after = await current(h);
      expect(after.review.toConfirm, isEmpty);
      expect(
        after.review.missingInApp.map((m) => m.bank.reference),
        contains('b7'),
      );
      expect(after.review.absentFromBank.map((e) => e.id), contains('a8'));
      final entry = await h.container
          .read(transactionRepositoryProvider)
          .getById('a8');
      expect(entry?.source, TransactionSource.manual);
      expect(await bankStatus(h.db, 'b7'), isNull);
    });

    test(
      'unlink frees both lines of a pointed pair, without writing',
      () async {
        final h = await gapHarness();
        final state = await open(h);
        final pair = state.review.pointed.firstWhere((p) => p.entry.id == 'a7');

        await notifier(h).unlink(pair.entry, pair.bank);

        final after = await current(h);
        expect(
          after.review.pointed.map((p) => p.entry.id),
          isNot(contains('a7')),
        );
        expect(
          after.review.missingInApp.map((m) => m.bank.reference),
          contains('b6'),
        );
        expect(after.review.absentFromBank.map((e) => e.id), contains('a7'));
        final entry = await h.container
            .read(transactionRepositoryProvider)
            .getById('a7');
        expect(entry?.source, TransactionSource.manual);
      },
    );

    test('link takes the bank amount: -45,00 against -54,00', () async {
      final h = await gapHarness(
        extraEntries: [gapEntry('e45', DateTime(2026, 11, 20), -4500, 'Dîner')],
        extraBank: [
          gapBank('b54', DateTime(2026, 11, 21), -5400, 'CB LE BISTROT'),
        ],
      );
      final before = await open(h);
      expect(before.appBalance, const Money(210362));
      final entry = before.review.absentFromBank.firstWhere(
        (e) => e.id == 'e45',
      );
      final bank = before.review.missingInApp
          .firstWhere((m) => m.bank.reference == 'b54')
          .bank;

      await notifier(h).link(entry, bank);

      final stored = await h.container
          .read(transactionRepositoryProvider)
          .getById('e45');
      expect(stored?.source, TransactionSource.matched);
      expect(stored?.amount, const Money(-5400));
      expect(stored?.bankReference, 'b54');
      expect(stored?.date, DateTime(2026, 11, 20));
      expect(await bankStatus(h.db, 'b54'), 'done');
      expect((await current(h)).appBalance, const Money(209462));
    });

    test('link closes the open item aiming at the bank transaction', () async {
      final h = await gapHarness(
        extraEntries: [gapEntry('e45', DateTime(2026, 11, 20), -4500, 'Dîner')],
        extraBank: [
          gapBank('b54', DateTime(2026, 11, 21), -5400, 'CB LE BISTROT'),
        ],
      );
      final bank = gapBank(
        'b54',
        DateTime(2026, 11, 21),
        -5400,
        'CB LE BISTROT',
      );
      await h.container.read(bankSyncRepositoryProvider).replaceOpenItems([
        NewTransactionItem(bank: bank),
      ]);
      final state = await open(h);

      await notifier(h).link(
        state.review.absentFromBank.firstWhere((e) => e.id == 'e45'),
        bank,
      );

      expect(await openItems(h), isEmpty);
    });
  });

  group('missing and absent lines', () {
    test('addFromBank creates a bank entry and closes its open item', () async {
      final h = await gapHarness();
      final b8 = mockupBankTx('b8');
      await h.container.read(bankSyncRepositoryProvider).replaceOpenItems([
        NewTransactionItem(bank: b8),
      ]);
      await open(h);

      await notifier(h).addFromBank(b8, 'cat-groceries');

      final entries = await h.container
          .read(transactionRepositoryProvider)
          .watchAll(accountId: gapAccount)
          .first;
      final added = entries.singleWhere((t) => t.bankReference == 'b8');
      expect(added.source, TransactionSource.bank);
      expect(added.amount, const Money(-680));
      expect(added.categoryId, 'cat-groceries');
      expect(added.label, 'CB BOULANGERIE MARIE');
      expect(added.date, DateTime(2026, 11, 18));
      expect(await bankStatus(h.db, 'b8'), 'done');
      expect(await openItems(h), isEmpty);
      final after = await current(h);
      expect(
        after.review.confirmed.map((p) => p.bank.reference),
        contains('b8'),
      );
      expect(after.appBalance, const Money(214182));
    });

    test('moveToAccount sends the entry to the joint account', () async {
      final h = await gapHarness();
      final state = await open(h);
      final kebab = state.review.absentFromBank.singleWhere(
        (e) => e.id == 'a5',
      );
      final jointBefore = await balanceOf(h.container, DemoData.jointAccountId);

      await notifier(h).moveToAccount(kebab, DemoData.jointAccountId);

      final moved = await h.container
          .read(transactionRepositoryProvider)
          .getById('a5');
      expect(moved?.accountId, DemoData.jointAccountId);
      expect(
        await balanceOf(h.container, DemoData.jointAccountId),
        jointBefore + const Money(-950),
      );
      final after = await current(h);
      expect(after.appBalance, const Money(215812));
      expect(after.review.absentFromBank, isEmpty);
    });

    test(
      'moveToAccount is refused when the other leg of a transfer is there',
      () async {
        final h = await gapHarness();
        await h.container
            .read(transactionRepositoryProvider)
            .addTransfer(
              transferId: 't1',
              fromTransactionId: 't-out',
              toTransactionId: 't-in',
              fromAccountId: gapAccount,
              toAccountId: DemoData.jointAccountId,
              amount: const Money(2000),
              date: DateTime(2026, 11, 15),
              label: 'Virement',
            );
        final state = await open(h);
        final leg = state.review.absentFromBank.singleWhere(
          (e) => e.id == 't-out',
        );

        await expectLater(
          notifier(h).moveToAccount(leg, DemoData.jointAccountId),
          throwsA(anything),
        );

        final stored = await h.container
            .read(transactionRepositoryProvider)
            .getById('t-out');
        expect(stored?.accountId, gapAccount);
      },
    );

    test('delete removes the entry and its amount from the balance', () async {
      final h = await gapHarness();
      final state = await open(h);
      final kebab = state.review.absentFromBank.singleWhere(
        (e) => e.id == 'a5',
      );

      await notifier(h).delete(kebab);

      expect(
        await h.container.read(transactionRepositoryProvider).getById('a5'),
        isNull,
      );
      final after = await current(h);
      expect(after.appBalance, const Money(215812));
      expect(after.review.absentFromBank, isEmpty);
    });
  });

  group('finish', () {
    test('links the pointed pairs and closes the balance gap item', () async {
      final h = await gapHarness();
      await h.container.read(bankSyncRepositoryProvider).replaceOpenItems([
        const BalanceGapItem(
          accountId: gapAccount,
          bankBalance: Money(206402),
          appBalance: Money(214862),
        ),
      ]);
      await open(h);

      await notifier(h).finish();

      final repo = h.container.read(transactionRepositoryProvider);
      for (final (id, ref) in [('a4', 'b4'), ('a6', 'b5'), ('a7', 'b6')]) {
        final entry = await repo.getById(id);
        expect(entry?.source, TransactionSource.matched, reason: id);
        expect(entry?.bankReference, ref, reason: id);
        expect(await bankStatus(h.db, ref), 'done', reason: ref);
      }
      expect(await openItems(h), isEmpty);
      final rows = await h.db.select(h.db.reconciliationItems).get();
      expect(rows.single.key, 'gap:$gapAccount');
      expect(rows.single.status, 'resolved');
      expect(rows.single.decision, 'explained');
    });
  });
}
