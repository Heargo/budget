import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/bank_source.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;

import 'pump_app.dart';

/// A bank that must never be asked anything: counts and refuses every call.
class ForbiddenBankSource implements BankSource {
  int calls = 0;

  Never _refuse() {
    calls++;
    throw StateError('BankSource must not be called');
  }

  @override
  Future<List<String>> linkedAccountIds() async => _refuse();

  @override
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  ) async => _refuse();

  @override
  Future<Money?> fetchBalance(String accountId) async => _refuse();
}

/// A container on [db], clock on the test day, [source] as the bank.
ProviderContainer bankLinksContainer(
  AppDatabase db,
  BankSource source, {
  List<Override> overrides = const [],
}) => ProviderContainer(
  overrides: [
    databaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(FixedClock(testNow)),
    bankSourceProvider.overrideWithValue(source),
    ...overrides,
  ],
);

/// Every stored operation and bank transaction, as plain maps sorted by id:
/// two equal snapshots mean a strictly identical state.
Future<Map<String, List<Map<String, Object?>>>> snapshot(AppDatabase db) async {
  final entries = [
    for (final r in await db.select(db.transactions).get()) r.toJson(),
  ]..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));
  final bank = [
    for (final r in await db.select(db.bankTransactions).get()) r.toJson(),
  ]..sort((a, b) => '${a['id']}'.compareTo('${b['id']}'));
  return {'entries': entries, 'bank': bank};
}

/// Status of the stored bank transaction [reference] (`pending` or `done`).
Future<String?> storedStatus(AppDatabase db, String reference) async {
  for (final r in await db.select(db.bankTransactions).get()) {
    if (r.reference == reference) return r.status;
  }
  return null;
}
