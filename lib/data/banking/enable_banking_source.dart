import 'dart:convert';

import '../../domain/bank_source.dart';
import '../../domain/money.dart';
import '../../domain/reconciliation/reconciliation.dart';
import '../../domain/secret_store.dart';
import 'enable_banking_client.dart';

/// [BankSource] on Enable Banking: the bank accounts linked to app accounts
/// (`uid` → app account id, kept in the [SecretStore]).
class EnableBankingSource implements BankSource {
  EnableBankingSource({
    required EnableBankingClient client,
    required this.store,
  }) : clientFactory = (() async => client);

  /// The client is built on first use (it needs the saved application id).
  EnableBankingSource.lazy({required this.clientFactory, required this.store});

  final Future<EnableBankingClient> Function() clientFactory;
  final SecretStore store;

  Future<Map<String, String>> _links() async {
    final raw = await store.read(SecretKeys.linkedAccounts);
    if (raw == null || raw.isEmpty) return const {};
    return (jsonDecode(raw) as Map<String, dynamic>).cast<String, String>();
  }

  @override
  Future<List<String>> linkedAccountIds() async => [
    ...{...(await _links()).values},
  ];

  Future<List<String>> _uids(String accountId) async {
    final links = await _links();
    return [
      for (final e in links.entries)
        if (e.value == accountId) e.key,
    ];
  }

  @override
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  ) async {
    final client = await clientFactory();
    final result = <BankTransaction>[];
    for (final uid in await _uids(accountId)) {
      final fetched = await client.getTransactions(uid, from: from, to: to);
      for (final t in fetched) {
        result.add(
          BankTransaction(
            reference: t.reference,
            accountId: accountId,
            bookingDate: t.bookingDate,
            amount: t.amount,
            rawLabel: t.rawLabel,
          ),
        );
      }
    }
    return result;
  }

  @override
  Future<Money?> fetchBalance(String accountId) async {
    final client = await clientFactory();
    final uids = await _uids(accountId);
    if (uids.isEmpty) return null;
    final balances = await client.getBalances(uids.first);
    for (final type in const ['CLBD', 'ITAV']) {
      for (final b in balances) {
        if (b.type == type) return b.amount;
      }
    }
    return null;
  }
}
