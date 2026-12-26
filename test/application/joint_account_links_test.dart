import 'package:budget/application/bank_links.dart';
import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  const joint = DemoData.jointAccountId;
  const lea = '$joint:other';

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = await demoDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// An expense made by Léa on the joint account, saved by the entry use case.
  Future<String> addLeaExpense() async {
    await addTransaction(
      repository: container.read(transactionRepositoryProvider),
      accounts: container.read(accountRepositoryProvider),
      clock: container.read(clockProvider),
      accountId: joint,
      amount: const Money(-1250),
      label: 'Marché',
      personId: lea,
    );
    final rows = await db.select(db.transactions).get();
    return rows.singleWhere((t) => t.label == 'Marché').id;
  }

  test('an entry naming a person stores the persons of a joint account that '
      'had none', () async {
    await addLeaExpense();

    final account = await container
        .read(accountRepositoryProvider)
        .getById(joint);
    expect(account!.people.map((p) => p.id), ['$joint:me', lea]);
    expect(account.myPersonId, '$joint:me');
  });

  test('linking then unlinking a bank transaction keeps the person', () async {
    final id = await addLeaExpense();
    await container.read(bankSyncRepositoryProvider).importNew([
      BankTransaction(
        reference: 'x-1',
        accountId: joint,
        bookingDate: DateTime(2026, 11, 27),
        amount: const Money(-1250),
        rawLabel: 'CB MARCHE',
      ),
    ]);
    final transactions = container.read(transactionRepositoryProvider);

    await container.read(linkBankTransactionProvider)('x-1', id);
    final linked = (await transactions.getById(id))!;
    expect(linked.bankReference, 'x-1');
    expect(linked.personId, lea);

    await container.read(unlinkBankTransactionProvider)('x-1');
    final unlinked = (await transactions.getById(id))!;
    expect(unlinked.bankReference, isNull);
    expect(unlinked.personId, lea);
  });
}
