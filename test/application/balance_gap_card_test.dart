import 'package:budget/application/balance_gap.dart';
import 'package:budget/application/bank_links.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_bank_source.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_links_setup.dart';
import '../helpers/pump_app.dart';

/// The demo bank with a balance above the app's: the gap is negative.
class _RichBank extends DemoBankSource {
  @override
  Future<Money?> fetchBalance(String accountId) async =>
      accountId == DemoData.currentAccountId ? const Money(220000) : null;
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  Future<void> setUpWith(DemoBankSource bank) async {
    db = await demoDatabase();
    container = bankLinksContainer(db, bank);
    await container.read(runSyncProvider)();
  }

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// The card of the current account, once the provider has been listened to.
  Future<BalanceGapCard> card() async {
    final sub = container.listen(balanceGapCardsProvider, (_, _) {});
    addTearDown(sub.close);
    // A stream: let the latest event through.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final cards = await container.read(balanceGapCardsProvider.future);
    return cards.singleWhere((c) => c.accountId == DemoData.currentAccountId);
  }

  Future<List<Transaction>> adjustments() async => [
    for (final t
        in await container.read(transactionRepositoryProvider).watchAll().first)
      if (t.source == TransactionSource.adjustment) t,
  ];

  group('the card of the demo gap', () {
    setUp(() => setUpWith(DemoBankSource()));

    test('counters 3 / 2 / 5, app 2 148,62, bank 2 064,02, gap 84,60 '
        'more in the app', () async {
      final c = await card();

      expect(c.pending, 3);
      expect(c.absent, 2);
      expect(c.unentered, 5);
      expect(c.appBalance, const Money(214862));
      expect(c.bankBalance, const Money(206402));
      expect(c.gap, const Money(8460));
      expect(c.adjustment, isNull);
    });

    test('adding SNCF then linking Le Petit Bistrot with its amount '
        'corrected: counters 2 / 2 / 3 and gap 8,60, without a sync', () async {
      await container.read(addFromBankProvider)('demo-k1');
      await container.read(linkBankTransactionProvider)(
        'demo-k4',
        'tx-15',
        correctAmount: true,
      );

      final c = await card();

      expect(c.pending, 2);
      expect(c.absent, 2);
      expect(c.unentered, 3);
      expect(c.appBalance, const Money(207262));
      expect(c.bankBalance, const Money(206402));
      expect(c.gap, const Money(860));
    });

    test('the adjustment aligns the app on the bank: −84,60 € in Divers, '
        'dated today', () async {
      await container.read(adjustBalanceGapProvider)(DemoData.currentAccountId);

      final created = (await adjustments()).single;
      expect(created.amount, const Money(-8460));
      expect(created.categoryId, 'cat-misc');
      expect(created.label, 'Ajustement de solde');
      expect(created.accountId, DemoData.currentAccountId);
      expect(created.date, DateTime(2026, 11, 27));
      expect(created.bankReference, isNull);
      final c = await card();
      expect(c.appBalance, const Money(206402));
      expect(c.gap, const Money(0));
      expect(c.adjustment, const Money(-8460));
      // Pending entries stay pending: the adjustment does not link anything.
      expect(c.pending, 3);
      expect(c.unentered, 5);
    });

    test('the adjustment counts as of the moment of the click, after other '
        'links', () async {
      await container.read(addFromBankProvider)('demo-k1');

      await container.read(adjustBalanceGapProvider)(DemoData.currentAccountId);

      expect((await adjustments()).single.amount, const Money(-1760));
      expect((await card()).gap, const Money(0));
    });

    test('undoing the adjustment removes it and brings the gap back', () async {
      final undo = await container.read(adjustBalanceGapProvider)(
        DemoData.currentAccountId,
      );

      await undo();

      expect(await adjustments(), isEmpty);
      final c = await card();
      expect(c.gap, const Money(8460));
      expect(c.adjustment, isNull);
    });
  });

  group('the card of a negative gap', () {
    setUp(() => setUpWith(_RichBank()));

    test('the app shows 51,38 less than the bank', () async {
      final c = await card();

      expect(c.bankBalance, const Money(220000));
      expect(c.gap, const Money(-5138));
    });

    test('the adjustment is +51,38 € in Autre revenu', () async {
      await container.read(adjustBalanceGapProvider)(DemoData.currentAccountId);

      final created = (await adjustments()).single;
      expect(created.amount, const Money(5138));
      expect(created.categoryId, 'cat-other-income');
      expect(created.source, TransactionSource.adjustment);
      expect((await card()).adjustment, const Money(5138));
    });
  });
}
