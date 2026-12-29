import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/repositories/drift_settings_repository.dart'
    show defaultAccountIdKey;
import '../domain/budget_error.dart';
import '../domain/model/account.dart';
import '../domain/model/color_ref.dart';
import '../domain/model/joint_people.dart';
import '../domain/money.dart';
import 'categories.dart';
import 'default_account.dart';
import 'entry.dart';
import 'joint_people.dart';
import 'providers.dart';

const _uuid = Uuid();

/// Cents of a free-typed euro balance ("500", "-12,5"); null when invalid.
/// Unlike a budget, it may be zero or negative.
int? parseBalanceCents(String? input) =>
    parseEuroCents(input ?? '', allowNegative: true);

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
  String? monthlyBudget,
  String? myName,
  String? otherName,
}) async {
  var account = Account(
    id: _uuid.v4(),
    name: name.trim(),
    shortName: shortName.trim(),
    number: number.trim(),
    kind: kind,
    colorRef: colorRef,
    openingBalance: currentBalance,
    monthlyBudget: monthlyBudget == null ? null : _budgetOf(monthlyBudget),
  );
  if (kind == AccountKind.joint) {
    account = withJointPeople(
      account,
      renamePeople(
        jointPeopleOf(account),
        myName: myName,
        otherName: otherName,
      ),
    );
  }
  await ref.read(accountRepositoryProvider).add(account);
  return account;
}

/// The persons the lists can name, by identifier.
final doneByProvider = Provider.autoDispose<Map<String, DoneBy>>(
  (ref) => personsById(ref.watch(accountsProvider).value ?? const []),
);

Money? _budgetOf(String input) {
  final cents = parseBudgetCents(input);
  return cents == null ? null : Money(cents);
}

/// Sets the monthly budget of an account; null removes it.
Future<void> setAccountMonthlyBudget(Ref ref, String id, Money? budget) async {
  final repository = ref.read(accountRepositoryProvider);
  await repository.inTransaction(() async {
    final a = await repository.getById(id);
    if (a == null) throw AccountNotFound(id);
    await repository.update(
      Account(
        id: a.id,
        name: a.name,
        shortName: a.shortName,
        number: a.number,
        kind: a.kind,
        colorRef: a.colorRef,
        openingBalance: a.openingBalance,
        bankAccountUid: a.bankAccountUid,
        monthlyBudget: budget,
        people: a.people,
        myPersonId: a.myPersonId,
      ),
    );
  });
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
  String? monthlyBudget,
  String? myName,
  String? otherName,
}) async {
  final repository = ref.read(accountRepositoryProvider);
  await repository.inTransaction(() async {
    final existing = await repository.getById(id);
    if (existing == null) throw AccountNotFound(id);
    if (kind != null && kind != AccountKind.joint) {
      final share = await ref.read(sharingRepositoryProvider).read();
      if (share?.accountId == id) throw SharedAccountLocked(id);
    }
    final present = await repository.watchBalance(id).first;
    // The persons stay when the mode is off.
    final joint = (kind ?? existing.kind) == AccountKind.joint
        ? renamePeople(
            jointPeopleOf(existing),
            myName: myName,
            otherName: otherName,
          )
        : null;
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
        monthlyBudget: monthlyBudget == null
            ? existing.monthlyBudget
            : _budgetOf(monthlyBudget),
        people: joint?.people ?? existing.people,
        myPersonId: joint?.me ?? existing.myPersonId,
      ),
    );
  });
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
/// scheduled payments); the default account until another is tapped.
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
    return ref.watch(defaultAccountIdProvider);
  }

  void select(String id) {
    _chosen = id;
    state = id;
  }
}

/// Stores [ids] as the display order of the accounts. With no default
/// account chosen, the one used so far (the first) is kept as default so that
/// moving accounts around does not change what the entry screen opens on.
Future<void> reorderAccounts(Ref ref, List<String> ids) async {
  final repository = ref.read(accountRepositoryProvider);
  final settings = ref.read(settingsRepositoryProvider);
  final accounts = ref.read(accountsProvider).value ?? const <Account>[];
  final stored = await settings.get(defaultAccountIdKey);
  if (accounts.isNotEmpty && !accounts.any((a) => a.id == stored)) {
    await settings.setDefaultAccountId(accounts.first.id);
  }
  await repository.reorder(ids);
}
