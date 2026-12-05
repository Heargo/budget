import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/data/repositories/drift_scheduled_payment_repository.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/model/scheduled_payment.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/recurrence/recurrence.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

const _all = AccountFilter.all();
const _accounts = [
  DemoData.currentAccountId,
  DemoData.jointAccountId,
  DemoData.savingsAccountId,
];

Future<void> _addTransfer(AppDatabase db) =>
    DriftScheduledPaymentRepository(db).upsert(
      ScheduledPayment(
        id: 'sp-test-transfer',
        accountId: DemoData.currentAccountId,
        amount: const Money(-45000),
        label: 'Virement test',
        kind: ScheduledPaymentKind.transfer,
        recurrence: RecurrencePreset.monthly.toRecurrence(
          start: DateTime(2026, 12, 10),
          end: const RecurrenceEnd.never(),
        ),
        toAccountId: DemoData.savingsAccountId,
      ),
    );

ProviderContainer _container(AppDatabase db) {
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      clockProvider.overrideWithValue(FixedClock(testNow)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<AccountBalanceForecast> _read(
  ProviderContainer container,
  AccountFilter filter,
) {
  final provider = filterBalanceForecastProvider(filter);
  container.listen(provider, (_, _) {});
  return container.read(provider.future);
}

Future<AppDatabase> _demo({bool history = false}) async {
  final db = AppDatabase(NativeDatabase.memory());
  if (history) {
    await seedDemoWithHistory(db);
  } else {
    await DemoData.seed(db);
  }
  addTearDown(db.close);
  return db;
}

List<int> _cents(AccountBalanceForecast f) => [
  for (final p in f.forecast.points) p.balance.cents,
];

void main() {
  test('all accounts: the sum of the balances today, 31 days', () async {
    final container = _container(await _demo());

    final f = await _read(container, _all);

    expect(f.forecast.points, hasLength(31));
    expect(f.forecast.points.first.date, DateTime(2026, 11, 27));
    // 2 148,62 + joint + savings = 11 532,72 € on the home screen.
    expect(f.forecast.points.first.balance, const Money(1153272));
  });

  test('all accounts: each day is the sum of the three accounts', () async {
    final container = _container(await _demo());

    final all = _cents(await _read(container, _all));
    final parts = [
      for (final id in _accounts)
        _cents(await _read(container, AccountFilter.account(id))),
    ];

    expect(all, [
      for (var i = 0; i < 31; i++) parts.fold(0, (sum, c) => sum + c[i]),
    ]);
    expect(all.last, isNot(parts.first.last));
  });

  test(
    'all accounts: the events of every account, with their labels',
    () async {
      final container = _container(await _demo());

      final f = await _read(container, _all);
      final byLabel = {for (final e in f.forecast.events) e.label: e.amount};

      expect(byLabel['Assurance auto'], const Money(-5420));
      expect(byLabel['Panier bio'], const Money(-3200));
      expect(byLabel['Épargne auto'], const Money(2500));
    },
  );

  test('a transfer between two accounts cancels in the sum', () async {
    final plain = _cents(await _read(_container(await _demo()), _all));
    final withTransferDb = await _demo();
    await _addTransfer(withTransferDb);

    final withTransfer = _cents(await _read(_container(withTransferDb), _all));

    expect(withTransfer, plain);
  });

  test('one account alone gives its own forecast', () async {
    final container = _container(await _demo());
    const filter = AccountFilter.account(DemoData.currentAccountId);

    final f = await _read(container, filter);

    expect(f.forecast.points.first.balance, const Money(214862));
    expect(f.forecast.points.last.balance, const Money(301305));
    final own = await container.read(
      balanceForecastProvider(DemoData.currentAccountId).future,
    );
    expect(_cents(f), _cents(own));
  });

  test('includeVariableProvider applies to the sum', () async {
    final container = _container(await _demo(history: true));

    final withVariable = _cents(await _read(container, _all));
    container.read(includeVariableProvider.notifier).set(false);
    final without = _cents(await _read(container, _all));

    expect(without.first, withVariable.first);
    expect(without.last, greaterThan(withVariable.last));
  });
}
