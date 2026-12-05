import 'package:budget/application/associations.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_bank_sync_repository.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/enable_banking_sync_setup.dart';
import '../helpers/pump_app.dart';

const _joint = DemoData.jointAccountId;

void main() {
  late AppDatabase db;
  late SyncBankServer server;
  late ProviderContainer container;

  Future<void> start() async {
    container = syncContainer(db: db, server: server, store: connectedStore());
  }

  setUp(() async {
    db = await demoDatabase();
    server = SyncBankServer();
    await start();
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<AssociationsView> view({
    AssociationStatus status = AssociationStatus.all,
    AccountFilter account = const AccountFilter.all(),
    String query = '',
  }) {
    final provider = associationsProvider(
      AssociationsFilter(status: status, account: account, query: query),
    );
    container.listen(provider, (_, _) {});
    return container.read(provider.future);
  }

  List<String> refs(AssociationsView v) => [
    for (final day in v.days)
      for (final row in day.rows) row.bank.reference,
  ];

  test('demo: 22 transactions, 16 linked, 6 not entered', () async {
    final v = await view();
    expect(v.total, 22);
    expect(v.linked, 16);
    expect(v.unentered, 6);
    expect(v.unenteredAll, 6);
    expect(v.shown, 22);
  });

  test('grouped by bank day, newest day first, in the bank order', () async {
    final v = await view();
    expect(
      [for (final d in v.days) d.day],
      [
        DateTime(2026, 11, 27),
        DateTime(2026, 11, 26),
        DateTime(2026, 11, 25),
        DateTime(2026, 11, 24),
        DateTime(2026, 11, 23),
        DateTime(2026, 11, 22),
        DateTime(2026, 11, 20),
        DateTime(2026, 11, 17),
        DateTime(2026, 11, 15),
        DateTime(2026, 11, 14),
        DateTime(2026, 11, 12),
        DateTime(2026, 11, 10),
        DateTime(2026, 11, 8),
        DateTime(2026, 11, 6),
        DateTime(2026, 11, 3),
        DateTime(2026, 11, 2),
        DateTime(2026, 11, 1),
        DateTime(2026, 10, 30),
      ],
    );
    expect(
      [for (final r in v.days.first.rows) r.bank.reference],
      ['demo-k1', 'demo-k2'],
    );
    expect(v.days.first.rows.first.entry, isNull);
  });

  test('a day total is the sum of its debits only', () async {
    final v = await view();
    Money debits(int day) =>
        v.days.firstWhere((d) => d.day == DateTime(2026, 11, day)).debits;
    expect(debits(27), const Money(-7799));
    expect(debits(26), const Money(-7740));
    // 25 Nov: -12,80 and a +18,50 credit that does not count.
    expect(debits(25), const Money(-1280));
    // 1 Nov holds the salary only.
    expect(debits(1), const Money(0));
  });

  test('a row carries the operation holding the bank reference', () async {
    final v = await view();
    final salary = v.days
        .firstWhere((d) => d.day == DateTime(2026, 11, 1))
        .rows
        .single;
    expect(salary.bank.reference, 'demo-k14');
    expect(salary.entry?.id, 'tx-01');
    expect(salary.entry?.label, 'Salaire');
  });

  test('Not entered keeps the 6 lines without operation', () async {
    final v = await view(status: AssociationStatus.unentered);
    expect(refs(v).toSet(), {
      'demo-k1',
      'demo-k2',
      'demo-k4',
      'demo-k9',
      'demo-k10',
      'demo-k13',
    });
    expect(v.shown, 6);
    // The counters do not follow the filter.
    expect(v.total, 22);
    expect(v.linked, 16);
  });

  test('Linked keeps the 16 lines with an operation', () async {
    final v = await view(status: AssociationStatus.linked);
    expect(refs(v).toSet(), {
      'demo-k3',
      'demo-k5',
      'demo-k6',
      'demo-k7',
      'demo-k8',
      'demo-k11',
      'demo-k12',
      'demo-k14',
      for (var k = 15; k <= 22; k++) 'demo-k$k',
    });
    expect(v.shown, 16);
  });

  test('an account keeps its own transactions and counters', () async {
    final v = await view(account: const AccountFilter.account(_joint));
    expect(refs(v).toSet(), {
      'demo-k5',
      'demo-k7',
      'demo-k10',
      'demo-k21',
      'demo-k22',
    });
    expect(v.total, 5);
    expect(v.linked, 4);
    expect(v.unentered, 1);
    // The Synchro card counts every account.
    expect(v.unenteredAll, 6);
  });

  test('an account and a status combine', () async {
    final v = await view(
      status: AssociationStatus.unentered,
      account: const AccountFilter.account(_joint),
    );
    expect(refs(v), ['demo-k10']);
  });

  test('search matches the bank label, ignoring case and accents', () async {
    expect(refs(await view(query: 'carrefour')), ['demo-k3']);
    expect(refs(await view(query: 'CARREFOUR')), ['demo-k3']);
    expect(refs(await view(query: 'marche')), ['demo-k5']);
    expect(refs(await view(query: 'zzz')), isEmpty);
  });

  test('search matches the label of the linked operation', () async {
    // The bank label of k14 holds "SALAIRE" too: use a bank line whose label
    // says nothing of its operation.
    await DriftBankSyncRepository(db).importNew([
      BankTransaction(
        reference: 'x-1',
        accountId: DemoData.currentAccountId,
        bookingDate: DateTime(2026, 11, 20),
        amount: const Money(-1500),
        rawLabel: 'CB XYZ 999',
      ),
    ]);
    await container
        .read(transactionRepositoryProvider)
        .add(
          Transaction(
            id: 'x-entry',
            accountId: DemoData.currentAccountId,
            date: DateTime(2026, 11, 20),
            amount: const Money(-1500),
            categoryId: 'cat-restaurants',
            label: 'Cantine scolaire',
            source: TransactionSource.matched,
            bankReference: 'x-1',
          ),
        );
    expect(refs(await view(query: 'cantine')), ['x-1']);
    expect(refs(await view(query: 'salaire')), ['demo-k14']);
  });

  test('search composes with the status', () async {
    final v = await view(status: AssociationStatus.unentered, query: 'cb');
    expect(refs(v).toSet(), {'demo-k1', 'demo-k4', 'demo-k9', 'demo-k10'});
    // The counters ignore the search.
    expect(v.total, 22);
  });

  test('last sync is null before any sync, then the stored date', () async {
    expect((await view()).lastSync, isNull);
    container.dispose();
    await DriftBankSyncRepository(db).setLastSync(DateTime(2026, 11, 27, 6, 2));
    await start();
    expect((await view()).lastSync, DateTime(2026, 11, 27, 6, 2));
  });

  test('reading and changing the filter never calls the bank', () async {
    await view();
    await view(status: AssociationStatus.unentered);
    await view(status: AssociationStatus.linked);
    await view(account: const AccountFilter.account(_joint));
    await view(query: 'carrefour');
    expect(server.sent, isEmpty);
  });
}
