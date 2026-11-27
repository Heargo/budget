import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/model/account.dart';
import '../domain/model/color_ref.dart';
import '../domain/money.dart';
import 'entry.dart';
import 'providers.dart';

const _uuid = Uuid();

final _balancePattern = RegExp(r'^(-)?(\d+)(?:[.,](\d{1,2}))?$');

/// Cents of a free-typed euro balance ("500", "-12,5"); null when invalid.
/// Unlike a budget, it may be zero or negative.
int? parseBalanceCents(String? input) {
  final match = _balancePattern.firstMatch((input ?? '').trim());
  if (match == null) return null;
  final cents =
      int.parse(match.group(2)!) * 100 +
      int.parse((match.group(3) ?? '0').padRight(2, '0'));
  return match.group(1) == null ? cents : -cents;
}

/// Creates an account whose opening balance is its [currentBalance] (a new
/// account has no transactions) and returns it.
Future<Account> addAccount(
  Ref ref, {
  required String name,
  required String shortName,
  required AccountKind kind,
  required String number,
  required ColorRef colorRef,
  required Money currentBalance,
}) async {
  final account = Account(
    id: _uuid.v4(),
    name: name.trim(),
    shortName: shortName.trim(),
    number: number.trim(),
    kind: kind,
    colorRef: colorRef,
    openingBalance: currentBalance,
  );
  await ref.read(accountRepositoryProvider).add(account);
  return account;
}

/// Edits an account. The opening balance moves by the gap between the
/// requested and the present balance, so transactions stay untouched.
Future<void> updateAccount(
  Ref ref, {
  required String id,
  String? name,
  String? shortName,
  AccountKind? kind,
  String? number,
  ColorRef? colorRef,
  required Money currentBalance,
}) async {
  final repository = ref.read(accountRepositoryProvider);
  final existing = (await repository.watchAll().first).firstWhere(
    (a) => a.id == id,
  );
  final present = await repository.watchBalance(id).first;
  await repository.update(
    Account(
      id: id,
      name: name?.trim() ?? existing.name,
      shortName: shortName?.trim() ?? existing.shortName,
      number: number?.trim() ?? existing.number,
      kind: kind ?? existing.kind,
      colorRef: colorRef ?? existing.colorRef,
      openingBalance: existing.openingBalance + (currentBalance - present),
      bankAccountUid: existing.bankAccountUid,
    ),
  );
}

/// Sum of the balances of all accounts; null until they are all loaded.
final accountsTotalProvider = Provider.autoDispose<Money?>((ref) {
  final accounts = ref.watch(accountsProvider).value;
  if (accounts == null) return null;
  var total = const Money(0);
  for (final a in accounts) {
    final balance = ref.watch(accountBalanceProvider(a.id)).value;
    if (balance == null) return null;
    total += balance;
  }
  return total;
});

/// The account whose sections are shown on the Comptes screen (and used by
/// scheduled payments); the current account until another is tapped.
final selectedAccountProvider =
    NotifierProvider<SelectedAccountNotifier, String?>(
      SelectedAccountNotifier.new,
    );

class SelectedAccountNotifier extends Notifier<String?> {
  String? _chosen;

  @override
  String? build() {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final chosen = _chosen;
    if (chosen != null && accounts.any((a) => a.id == chosen)) return chosen;
    for (final a in accounts) {
      if (a.kind == AccountKind.current) return a.id;
    }
    return accounts.isEmpty ? null : accounts.first.id;
  }

  void select(String id) {
    _chosen = id;
    state = id;
  }
}
