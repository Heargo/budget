import 'package:budget/application/providers.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/bank_fixtures.dart';
import '../helpers/pump_app.dart';
import '../helpers/sync_setup.dart';

class _MutableClock implements Clock {
  _MutableClock(this.current);

  DateTime current;

  @override
  DateTime now() => current;
}

void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late FakeBankSource source;
  late _MutableClock clock;

  setUp(() async {
    db = await syncDemoDatabase();
    clock = _MutableClock(testNow);
    source = FakeBankSource(transactions: loadBankFixture('five_cases'));
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
        bankSourceProvider.overrideWithValue(source),
      ],
    );
    final repo = container.read(transactionRepositoryProvider);
    Future<void> manual(
      String id,
      String account,
      int day,
      int cents,
      String category,
      String label,
    ) => repo.add(
      Transaction(
        id: id,
        accountId: account,
        date: DateTime(2026, 11, day),
        amount: Money(cents),
        categoryId: 'cat-$category',
        label: label,
        source: TransactionSource.manual,
      ),
    );
    await manual(
      'man-bis',
      DemoData.currentAccountId,
      25,
      -4500,
      'restaurants',
      'Le Petit Bis',
    );
    await manual(
      'man-music',
      DemoData.currentAccountId,
      24,
      -1099,
      'subscriptions',
      'Musique',
    );
    await manual(
      'man-hair',
      DemoData.currentAccountId,
      20,
      -2500,
      'health',
      'Coiffeur',
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<ReconciliationItem>> openItems() async {
    final sub = container.listen(openItemsProvider, (_, _) {});
    addTearDown(sub.close);
    return container.read(openItemsProvider.future);
  }

  Future<Transaction> tx(String id) async {
    final t = await container.read(transactionRepositoryProvider).getById(id);
    return t!;
  }

  Future<List<Transaction>> all() =>
      container.read(transactionRepositoryProvider).watchAll().first;

  Future<void> sync() => container.read(runSyncProvider)();

  Future<void> resolve(
    ReconciliationItem item,
    ReconciliationDecision decision, {
    String? categoryId,
  }) => container.read(resolveItemProvider)(
    item,
    decision,
    categoryId: categoryId,
  );

  test('runSync auto-matches the Boulangerie entry and opens the five '
      'cases', () async {
    await sync();

    final bakery = await tx('tx-10');
    expect(bakery.source, TransactionSource.matched);
    expect(bakery.bankReference, 'bak-1');

    final items = await openItems();
    expect(items, hasLength(5));
    expect(
      items.whereType<NewTransactionItem>().single.bank.reference,
      'sncf-1',
    );
    expect(items.whereType<AmountMismatchItem>().single.manual.id, 'man-bis');
    expect(items.whereType<LabelToLinkItem>().single.bank.reference, 'pp-1');
    expect(
      items.whereType<InternalTransferItem>().single.outgoing.reference,
      'vir-out',
    );
    expect(items.whereType<MissingEntryItem>().single.manual.id, 'man-hair');
  });

  test('a bank transaction dated 4 days after the entry is matched '
      'automatically', () async {
    await container
        .read(transactionRepositoryProvider)
        .add(
          Transaction(
            id: 'man-late',
            accountId: DemoData.currentAccountId,
            date: DateTime(2026, 11, 23),
            amount: const Money(-3000),
            categoryId: 'cat-health',
            label: 'Pharmacie',
            source: TransactionSource.manual,
          ),
        );
    source.add(
      BankTransaction(
        reference: 'ph-1',
        accountId: DemoData.currentAccountId,
        bookingDate: DateTime(2026, 11, 27),
        amount: const Money(-3000),
        rawLabel: 'CB PHARMACIE 27/11',
      ),
    );

    await sync();

    final late = await tx('man-late');
    expect(late.source, TransactionSource.matched);
    expect(late.bankReference, 'ph-1');
    expect(await openItems(), hasLength(5));
  });

  test('a second runSync on the same data imports nothing', () async {
    final first = await container.read(runSyncProvider)();
    final countAfterFirst = (await all()).length;
    final second = await container.read(runSyncProvider)();

    expect(first.imported, 6);
    expect(second.imported, 0);
    expect(await openItems(), hasLength(5));
    expect((await all()).length, countAfterFirst);
  });

  test('the next runSync fetches from last sync minus 7 days and skips '
      'older bookings', () async {
    await sync();
    source.requests.clear();
    clock.current = DateTime(2026, 12, 10, 10);
    source.add(
      BankTransaction(
        reference: 'old-1',
        accountId: DemoData.currentAccountId,
        bookingDate: DateTime(2026, 11, 18),
        amount: const Money(-900),
        rawLabel: 'CB OLD 18/11',
      ),
    );
    source.add(
      BankTransaction(
        reference: 'new-1',
        accountId: DemoData.currentAccountId,
        bookingDate: DateTime(2026, 11, 21),
        amount: const Money(-800),
        rawLabel: 'CB NEW 21/11',
      ),
    );

    final result = await container.read(runSyncProvider)();

    final request = source.requests.firstWhere(
      (r) => r.accountId == DemoData.currentAccountId,
    );
    expect(
      DateTime(request.from.year, request.from.month, request.from.day),
      DateTime(2026, 11, 20),
    );
    expect(
      DateTime(request.to.year, request.to.month, request.to.day),
      DateTime(2026, 12, 10),
    );
    expect(result.imported, 1);
    final items = await openItems();
    final references = items.whereType<NewTransactionItem>().map(
      (i) => i.bank.reference,
    );
    expect(references, contains('new-1'));
    expect(references, isNot(contains('old-1')));
  });

  test('Ajouter creates the bank transaction in its category', () async {
    await sync();
    final item = (await openItems()).whereType<NewTransactionItem>().single;

    await resolve(
      item,
      ReconciliationDecision.add,
      categoryId: 'cat-transport',
    );

    final created = (await all()).singleWhere(
      (t) => t.bankReference == 'sncf-1',
    );
    expect(created.amount, const Money(-6700));
    expect(created.accountId, DemoData.currentAccountId);
    expect(created.categoryId, 'cat-transport');
    expect(created.source, TransactionSource.bank);
    expect(created.date, DateTime(2026, 11, 26));
    expect((await openItems()).whereType<NewTransactionItem>(), isEmpty);
  });

  test('Ignorer creates nothing and the item does not come back', () async {
    await sync();
    final before = (await all()).length;
    final item = (await openItems()).whereType<NewTransactionItem>().single;

    await resolve(item, ReconciliationDecision.ignore);
    await sync();

    expect((await all()).length, before);
    expect((await openItems()).whereType<NewTransactionItem>(), isEmpty);
  });

  test('Corriger sets the entry to -54,00 and matches it', () async {
    await sync();
    final item = (await openItems()).whereType<AmountMismatchItem>().single;

    await resolve(item, ReconciliationDecision.correctToBank);

    final fixed = await tx('man-bis');
    expect(fixed.amount, const Money(-5400));
    expect(fixed.source, TransactionSource.matched);
    expect(fixed.bankReference, 'sumup-1');
    expect((await openItems()).whereType<AmountMismatchItem>(), isEmpty);
  });

  test('Garder la saisie keeps -45,00 and links it to the bank '
      'transaction', () async {
    await sync();
    final item = (await openItems()).whereType<AmountMismatchItem>().single;

    await resolve(item, ReconciliationDecision.keepEntry);

    final kept = await tx('man-bis');
    expect(kept.amount, const Money(-4500));
    expect(kept.source, TransactionSource.matched);
    expect(kept.bankReference, 'sumup-1');
    expect((await openItems()).whereType<AmountMismatchItem>(), isEmpty);
  });

  test('Lier matches the entry without creating a rule', () async {
    await sync();
    final item = (await openItems()).whereType<LabelToLinkItem>().single;

    await resolve(item, ReconciliationDecision.link);

    final linked = await tx('man-music');
    expect(linked.source, TransactionSource.matched);
    expect(linked.bankReference, 'pp-1');
    expect(linked.amount, const Money(-1099));

    await container
        .read(transactionRepositoryProvider)
        .add(
          Transaction(
            id: 'man-music-2',
            accountId: DemoData.currentAccountId,
            date: DateTime(2026, 11, 27),
            amount: const Money(-1099),
            categoryId: 'cat-subscriptions',
            label: 'Streaming',
            source: TransactionSource.manual,
          ),
        );
    source.add(
      BankTransaction(
        reference: 'pp-2',
        accountId: DemoData.currentAccountId,
        bookingDate: DateTime(2026, 11, 27),
        amount: const Money(-1099),
        rawLabel: 'CB PAYPAL *SPOTIFY 27/11',
      ),
    );
    await sync();
    expect((await tx('man-music-2')).source, TransactionSource.manual);
    expect(
      (await openItems()).whereType<LabelToLinkItem>().single.bank.reference,
      'pp-2',
    );
  });

  test('Lier + créer une règle matches the entry and the rule auto-matches '
      'the next sync', () async {
    await sync();
    final item = (await openItems()).whereType<LabelToLinkItem>().single;

    await resolve(item, ReconciliationDecision.linkAndLearn);

    final linked = await tx('man-music');
    expect(linked.source, TransactionSource.matched);
    expect(linked.bankReference, 'pp-1');

    await container
        .read(transactionRepositoryProvider)
        .add(
          Transaction(
            id: 'man-music-2',
            accountId: DemoData.currentAccountId,
            date: DateTime(2026, 11, 27),
            amount: const Money(-1099),
            categoryId: 'cat-subscriptions',
            label: 'Streaming',
            source: TransactionSource.manual,
          ),
        );
    source.add(
      BankTransaction(
        reference: 'pp-2',
        accountId: DemoData.currentAccountId,
        bookingDate: DateTime(2026, 11, 27),
        amount: const Money(-1099),
        rawLabel: 'CB PAYPAL *SPOTIFY 27/11',
      ),
    );
    await sync();

    final auto = await tx('man-music-2');
    expect(auto.source, TransactionSource.matched);
    expect(auto.bankReference, 'pp-2');
    expect((await openItems()).whereType<LabelToLinkItem>(), isEmpty);
  });

  test('Lier en virement records a linked pair of bank transactions', () async {
    await sync();
    final item = (await openItems()).whereType<InternalTransferItem>().single;

    await resolve(item, ReconciliationDecision.linkAsTransfer);

    final out = (await all()).singleWhere((t) => t.bankReference == 'vir-out');
    final inn = (await all()).singleWhere((t) => t.bankReference == 'vir-in');
    expect(out.amount, const Money(-30000));
    expect(out.accountId, DemoData.currentAccountId);
    expect(inn.amount, const Money(30000));
    expect(inn.accountId, DemoData.savingsAccountId);
    expect(out.transferId, isNotNull);
    expect(inn.transferId, out.transferId);
    expect(out.source, TransactionSource.bank);
    expect((await openItems()).whereType<InternalTransferItem>(), isEmpty);
  });

  test('Séparer records both movements without a transfer link', () async {
    await sync();
    final item = (await openItems()).whereType<InternalTransferItem>().single;

    await resolve(item, ReconciliationDecision.separate);

    final out = (await all()).singleWhere((t) => t.bankReference == 'vir-out');
    final inn = (await all()).singleWhere((t) => t.bankReference == 'vir-in');
    expect(out.transferId, isNull);
    expect(inn.transferId, isNull);
    expect(out.amount, const Money(-30000));
    expect(inn.amount, const Money(30000));
  });

  test('Payé en espèces keeps the Coiffeur entry and the item does not '
      'come back', () async {
    await sync();
    final item = (await openItems()).whereType<MissingEntryItem>().single;

    await resolve(item, ReconciliationDecision.paidInCash);
    await sync();

    final hair = await tx('man-hair');
    expect(hair.amount, const Money(-2500));
    expect(hair.source, TransactionSource.manual);
    expect((await openItems()).whereType<MissingEntryItem>(), isEmpty);
  });

  test('Supprimer removes the Coiffeur entry', () async {
    await sync();
    final item = (await openItems()).whereType<MissingEntryItem>().single;

    await resolve(item, ReconciliationDecision.deleteEntry);

    expect(
      await container.read(transactionRepositoryProvider).getById('man-hair'),
      isNull,
    );
    expect((await openItems()).whereType<MissingEntryItem>(), isEmpty);
  });
}
