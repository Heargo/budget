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

  test('runSync auto-matches the Boulangerie entry and nothing else: no '
      'other item is opened', () async {
    await sync();

    final bakery = await tx('tx-10');
    expect(bakery.source, TransactionSource.matched);
    expect(bakery.bankReference, 'bak-1');

    expect(await openItems(), isEmpty);
    expect((await tx('man-bis')).source, TransactionSource.manual);
    expect((await tx('man-bis')).amount, const Money(-4500));
    expect((await tx('man-music')).bankReference, isNull);
    expect((await tx('man-hair')).bankReference, isNull);
  });

  test('runSync creates no operation for the unmatched bank lines', () async {
    final before = (await all()).length;

    await sync();

    expect((await all()).length, before);
    expect((await all()).where((t) => t.bankReference == 'sncf-1'), isEmpty);
    expect((await all()).where((t) => t.bankReference == 'vir-out'), isEmpty);
  });

  test('a manual entry older than 7 days without bank line is not reported '
      'any more', () async {
    clock.current = DateTime(2026, 12, 20, 10);

    await sync();

    expect(await openItems(), isEmpty);
    expect(await tx('man-hair'), isNotNull);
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
    expect(await openItems(), isEmpty);
  });

  test('a second runSync on the same data imports nothing', () async {
    final first = await container.read(runSyncProvider)();
    final countAfterFirst = (await all()).length;
    final second = await container.read(runSyncProvider)();

    expect(first.imported, 6);
    expect(second.imported, 0);
    expect(await openItems(), isEmpty);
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
    final stored = await container
        .read(bankSyncRepositoryProvider)
        .known(DemoData.currentAccountId);
    final references = stored.map((b) => b.reference);
    expect(references, contains('new-1'));
    expect(references, isNot(contains('old-1')));
    expect(await openItems(), isEmpty);
  });
}
