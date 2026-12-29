import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../data/import/legacy_backup_reader.dart';
import '../domain/import/legacy_backup.dart';
import '../domain/import/savings_name.dart';
import '../domain/import/spreadsheet_parser.dart';
import '../domain/model/account.dart';
import '../domain/model/category.dart';
import '../domain/model/color_ref.dart';
import '../domain/model/scheduled_payment.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/reconciliation.dart';
import '../domain/recurrence/recurrence.dart';
import 'categories.dart' show useCaseRefProvider;
import 'providers.dart';

const _uuid = Uuid();

/// Number of colours in a palette's category colours.
const _paletteSize = 8;

/// Icon given to a category created by an import.
const _defaultIcon = 'dots';

String _outId(String id) => '$id:out';
String _inId(String id) => '$id:in';

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// A hand-entered operation, kept to spot rows already entered.
class ManualOperation {
  const ManualOperation(this.accountId, this.date, this.cents);

  final String accountId;
  final DateTime date;
  final int cents;
}

/// What an import would do: proposed matches and rows already known.
class ImportPreview {
  const ImportPreview({
    required this.file,
    required this.accountMatches,
    required this.categoryMatches,
    required this.importedIds,
    required this.manualOperations,
  });

  final SpreadsheetImport file;

  /// File name -> existing id; null means a new one.
  final Map<String, String?> accountMatches;
  final Map<String, String?> categoryMatches;

  /// Ids of the rows already imported.
  final Set<String> importedIds;

  /// The operations not coming from an import.
  final List<ManualOperation> manualOperations;

  int get alreadyImported => importedIds.length;

  /// Rows already entered with the proposed accounts.
  int get alreadyEntered => alreadyEnteredFor(const {});

  /// The account id a file account ends on: [accountChoices] win over the
  /// proposed match; null means a new account.
  String? accountFor(String name, Map<String, String?> accountChoices) =>
      accountChoices.containsKey(name)
      ? accountChoices[name]
      : accountMatches[name];

  /// Ids of the rows (not yet imported) matching a hand-entered operation on
  /// the account they end on.
  Set<String> enteredIdsFor(Map<String, String?> accountChoices) => {
    for (final e in [...file.expenses, ...file.incomes])
      if (!importedIds.contains(e.id) &&
          accountFor(e.account, accountChoices) != null &&
          manualOperations.any(
            (t) =>
                t.accountId == accountFor(e.account, accountChoices) &&
                t.cents == e.amount &&
                _sameDay(t.date, e.date),
          ))
        e.id,
  };

  int alreadyEnteredFor(Map<String, String?> accountChoices) =>
      enteredIdsFor(accountChoices).length;

  Iterable<String> get _rowIds => [
    for (final e in file.expenses) e.id,
    for (final e in file.incomes) e.id,
    for (final t in file.transfers) t.id,
  ];

  /// Rows that [applyImport] writes with [choices].
  int rowsToImport(ImportChoices choices) {
    final entered = choices.skipAlreadyEntered
        ? enteredIdsFor(choices.accounts)
        : const <String>{};
    return _rowIds
        .where((id) => !importedIds.contains(id) && !entered.contains(id))
        .length;
  }
}

/// The user's decisions; they win over the preview's proposals.
class ImportChoices {
  const ImportChoices({
    this.accounts = const {},
    this.categories = const {},
    this.skipAlreadyEntered = true,
  });

  final Map<String, String?> accounts;
  final Map<String, String?> categories;
  final bool skipAlreadyEntered;
}

class ImportResult {
  const ImportResult({required this.imported});

  final int imported;
}

String? _match(Iterable<(String, String)> existing, String name) {
  final key = foldName(name);
  for (final (id, existingName) in existing) {
    if (foldName(existingName) == key) return id;
  }
  return null;
}

/// Proposes matches and counts the rows already known. Writes nothing.
Future<ImportPreview> previewImport(Ref ref, SpreadsheetImport file) async {
  // Plain reads rather than the repositories' streams: one answer, no wait.
  final db = ref.read(databaseProvider);
  final accounts = await db.select(db.accounts).get();
  final categories = await db.select(db.categories).get();
  final transactions = await db.select(db.transactions).get();

  final expenseNames = {for (final e in file.expenses) e.category};
  final categoryMatches = <String, String?>{
    for (final name in file.categories.keys)
      name: _match([
        for (final c in categories)
          if (c.type ==
              (expenseNames.contains(name)
                      ? CategoryType.expense
                      : CategoryType.income)
                  .name)
            (c.id, c.name),
      ], name),
  };
  final accountMatches = <String, String?>{
    for (final name in file.accounts.keys)
      name: _match([for (final a in accounts) (a.id, a.name)], name),
  };

  final existingIds = {for (final t in transactions) t.id};
  final importedIds = <String>{
    for (final e in [...file.expenses, ...file.incomes])
      if (existingIds.contains(e.id)) e.id,
    for (final t in file.transfers)
      if (existingIds.contains(_outId(t.id))) t.id,
  };
  final manualOperations = [
    for (final t in transactions)
      if (t.source != TransactionSource.imported.name)
        ManualOperation(t.accountId, t.date, t.amount),
  ];
  return ImportPreview(
    file: file,
    accountMatches: accountMatches,
    categoryMatches: categoryMatches,
    importedIds: importedIds,
    manualOperations: manualOperations,
  );
}

/// Creates the new accounts and categories and writes the operations, all in
/// one transaction. Rows already imported are skipped, and so are rows
/// already entered when [ImportChoices.skipAlreadyEntered] is set.
Future<ImportResult> applyImport(
  Ref ref,
  ImportPreview preview,
  ImportChoices choices,
) {
  final accountRepository = ref.read(accountRepositoryProvider);
  final categoryRepository = ref.read(categoryRepositoryProvider);
  final transactionRepository = ref.read(transactionRepositoryProvider);
  final file = preview.file;
  final expenseNames = {for (final e in file.expenses) e.category};

  return accountRepository.inTransaction(() async {
    final accountIds = <String, String>{};
    final db = ref.read(databaseProvider);
    var accountCount = (await db.select(db.accounts).get()).length;
    for (final name in file.accounts.keys) {
      final chosen = choices.accounts.containsKey(name)
          ? choices.accounts[name]
          : preview.accountMatches[name];
      if (chosen != null) {
        accountIds[name] = chosen;
        continue;
      }
      final account = Account(
        id: _uuid.v4(),
        name: name,
        shortName: name,
        number: '0000',
        kind: isSavingsAccountName(name)
            ? AccountKind.savings
            : AccountKind.current,
        colorRef: ColorRef.palette(accountCount++ % _paletteSize),
        openingBalance: const Money(0),
      );
      await accountRepository.add(account);
      accountIds[name] = account.id;
    }

    final categoryIds = <String, String>{};
    var categoryCount = (await db.select(db.categories).get()).length;
    for (final name in file.categories.keys) {
      final chosen = choices.categories.containsKey(name)
          ? choices.categories[name]
          : preview.categoryMatches[name];
      if (chosen != null) {
        categoryIds[name] = chosen;
        continue;
      }
      final category = Category(
        id: _uuid.v4(),
        type: expenseNames.contains(name)
            ? CategoryType.expense
            : CategoryType.income,
        name: name,
        iconId: _defaultIcon,
        colorRef: ColorRef.palette(categoryCount++ % _paletteSize),
        archived: false,
      );
      await categoryRepository.upsert(category);
      categoryIds[name] = category.id;
    }

    final entered = choices.skipAlreadyEntered
        ? preview.enteredIdsFor(choices.accounts)
        : const <String>{};
    bool skip(String id) =>
        preview.importedIds.contains(id) || entered.contains(id);

    var imported = 0;
    for (final e in [...file.expenses, ...file.incomes]) {
      if (skip(e.id)) continue;
      await transactionRepository.add(
        Transaction(
          id: e.id,
          accountId: accountIds[e.account]!,
          date: e.date,
          amount: Money(e.amount),
          categoryId: categoryIds[e.category],
          label: e.comment,
          source: TransactionSource.imported,
        ),
      );
      imported++;
    }
    for (final t in file.transfers) {
      if (skip(t.id)) continue;
      for (final (id, account, cents) in [
        (_outId(t.id), t.from, -t.amount),
        (_inId(t.id), t.to, t.amount),
      ]) {
        await transactionRepository.add(
          Transaction(
            id: id,
            accountId: accountIds[account]!,
            date: t.date,
            amount: Money(cents),
            label: t.comment,
            source: TransactionSource.imported,
            transferId: t.id,
          ),
        );
      }
      imported++;
    }
    return ImportResult(imported: imported);
  });
}

/// Balances of an existing account, as the old app has it and as it would
/// be here once the backup is imported.
class BalanceGap {
  const BalanceGap({
    required this.legacyBalance,
    required this.balanceAfterImport,
  });

  final int legacyBalance;
  final int balanceAfterImport;
}

/// An operation already in the base, to spot the backup's duplicates.
class KnownOperation {
  const KnownOperation(this.accountId, this.date, this.cents, this.label);

  final String accountId;
  final DateTime date;
  final int cents;
  final String label;
}

String _key(String accountId, DateTime date, int cents, String label) =>
    '$accountId|${date.year}-${date.month}-${date.day}|$cents|$label';

/// Icon of the old app -> our category icon.
String _legacyIcon(String icon) => switch (icon) {
  'products' => 'courses',
  'cafe' => 'cafe',
  'transport' => 'transport',
  'home' => 'maison',
  'present' => 'cadeau',
  'heart' => 'sante',
  'sport' => 'sport',
  'family' => 'famille',
  'education' => 'education',
  'travels' => 'voyage',
  'bank' => 'banque',
  'investing' => 'investissement',
  'prepaid' => 'frais',
  'clothes' => 'vetements',
  'green_energy' => 'energie',
  'friends' => 'amis',
  'chandelier' => 'sorties',
  'purse' => 'epargne',
  'electronics1' => 'electronique',
  'return' => 'remboursement',
  'repairs' => 'bricolage',
  'other' => 'autre',
  _ => _defaultIcon,
};

/// What importing a legacy backup would do. Writes nothing.
class LegacyImportPreview {
  const LegacyImportPreview({
    required this.backup,
    required this.accountMatches,
    required this.categoryMatches,
    required this.importedIds,
    required this.balances,
    required this.known,
  });

  final LegacyBackup backup;

  /// Backup name -> existing id; null means a new one.
  final Map<String, String?> accountMatches;
  final Map<String, String?> categoryMatches;

  /// Ids of the backup's operations and transfers already in the base.
  final Set<String> importedIds;

  /// Balance of every account here, by id.
  final Map<String, int> balances;

  /// Operations already imported from a spreadsheet.
  final List<KnownOperation> known;

  int get expenses => backup.entries.where((e) => e.amount < 0).length;
  int get incomes => backup.entries.where((e) => e.amount >= 0).length;
  int get transfers => backup.transfers.length;
  int get scheduled => backup.scheduled.length;

  /// Whether the backup has disabled payments (not imported by default).
  bool get hasDisabledScheduled => backup.scheduled.any((s) => !s.enabled);

  /// Payments that [applyLegacyImport] writes: the enabled ones, or all.
  int scheduledCount({bool includeDisabled = false}) =>
      backup.scheduled.where((s) => includeDisabled || s.enabled).length;
  int get uncategorized =>
      backup.entries.where((e) => e.categoryUid == null).length;
  int get rejected => backup.errors.length;

  Iterable<DateTime> get _dates => [
    for (final e in backup.entries) e.date,
    for (final t in backup.transfers) t.date,
  ];

  DateTime? get from =>
      _dates.isEmpty ? null : _dates.reduce((a, b) => a.isBefore(b) ? a : b);
  DateTime? get to =>
      _dates.isEmpty ? null : _dates.reduce((a, b) => a.isAfter(b) ? a : b);

  int get alreadyImported => skippedFor(const {}).length;

  /// Whether the backup category [name] is an income one.
  bool isIncomeCategory(String name) =>
      backup.categories.any((c) => c.name == name && c.isIncome);

  LegacyAccount? _account(String uid) {
    for (final a in backup.accounts) {
      if (a.uid == uid) return a;
    }
    return null;
  }

  String? _accountFor(String name, Map<String, String?> accountChoices) =>
      accountChoices.containsKey(name)
      ? accountChoices[name]
      : accountMatches[name];

  /// Ids (operations and transfers) not to write: already imported by id, or
  /// equal to an operation already imported from a spreadsheet.
  Set<String> skippedFor(Map<String, String?> accountChoices) {
    final left = <String, int>{};
    for (final k in known) {
      final key = _key(k.accountId, k.date, k.cents, k.label);
      left[key] = (left[key] ?? 0) + 1;
    }
    bool take(String? accountId, DateTime date, int cents, String label) {
      if (accountId == null) return false;
      final key = _key(accountId, date, cents, label);
      final n = left[key] ?? 0;
      if (n == 0) return false;
      left[key] = n - 1;
      return true;
    }

    final skipped = {...importedIds};
    for (final e in backup.entries) {
      if (skipped.contains(e.id)) continue;
      final name = _account(e.accountUid)?.name;
      if (name != null &&
          take(
            _accountFor(name, accountChoices),
            e.date,
            e.amount,
            e.comment,
          )) {
        skipped.add(e.id);
      }
    }
    for (final t in backup.transfers) {
      if (skipped.contains(t.id)) continue;
      final name = _account(t.fromAccountUid)?.name;
      if (name != null &&
          take(
            _accountFor(name, accountChoices),
            t.date,
            -t.fromAmount,
            t.comment,
          )) {
        skipped.add(t.id);
      }
    }
    return skipped;
  }

  /// What the operations to write add to the backup account [name].
  int movesFor(String name, Map<String, String?> accountChoices) {
    final skipped = skippedFor(accountChoices);
    var total = 0;
    for (final e in backup.entries) {
      if (!skipped.contains(e.id) && _account(e.accountUid)?.name == name) {
        total += e.amount;
      }
    }
    for (final t in backup.transfers) {
      if (skipped.contains(t.id)) continue;
      if (_account(t.fromAccountUid)?.name == name) total -= t.fromAmount;
      if (_account(t.toAccountUid)?.name == name) total += t.toAmount;
    }
    return total;
  }

  /// Null for an account created by the import.
  BalanceGap? balanceGapFor(
    String accountName,
    Map<String, String?> accountChoices,
  ) {
    final id = _accountFor(accountName, accountChoices);
    final present = id == null ? null : balances[id];
    final legacy = backup.accounts
        .where((a) => a.name == accountName)
        .firstOrNull;
    if (present == null || legacy == null) return null;
    return BalanceGap(
      legacyBalance: legacy.balance,
      balanceAfterImport: present + movesFor(accountName, accountChoices),
    );
  }

  /// Operations and transfers that [applyLegacyImport] writes.
  int rowsToImport(Map<String, String?> accountChoices) =>
      backup.entries.length +
      backup.transfers.length -
      skippedFor(accountChoices).length;
}

class LegacyImportChoices {
  const LegacyImportChoices({
    this.accounts = const {},
    this.categories = const {},
    this.adjustOpeningBalance = false,
    this.includeDisabledScheduled = false,
  });

  final Map<String, String?> accounts;
  final Map<String, String?> categories;
  final bool adjustOpeningBalance;
  final bool includeDisabledScheduled;
}

Interval _legacyInterval(LegacyPeriod period) => switch (period) {
  LegacyPeriod.day => const Interval(1, IntervalUnit.day),
  LegacyPeriod.week => const Interval(1, IntervalUnit.week),
  LegacyPeriod.month => const Interval(1, IntervalUnit.month),
  LegacyPeriod.quarter => const Interval(3, IntervalUnit.month),
  LegacyPeriod.year => const Interval(12, IntervalUnit.month),
};

/// Proposes matches and counts the operations already known. Writes nothing.
Future<LegacyImportPreview> previewLegacyImport(
  Ref ref,
  LegacyBackup backup,
) async {
  final db = ref.read(databaseProvider);
  final accounts = await db.select(db.accounts).get();
  final categories = await db.select(db.categories).get();
  final transactions = await db.select(db.transactions).get();
  final accountRepository = ref.read(accountRepositoryProvider);

  final usedAccounts = {
    for (final e in backup.entries) e.accountUid,
    for (final t in backup.transfers) ...[t.fromAccountUid, t.toAccountUid],
  };
  final proposed = [
    for (final a in backup.accounts)
      if ((a.isActive && !a.isArchived) || usedAccounts.contains(a.uid)) a,
  ];
  final usedCategories = {for (final e in backup.entries) e.categoryUid};
  final proposedCategories = [
    for (final c in backup.categories)
      if (!c.isArchived || usedCategories.contains(c.uid)) c,
  ];

  final accountMatches = <String, String?>{
    for (final a in proposed)
      a.name: _match([for (final x in accounts) (x.id, x.name)], a.name),
  };
  final categoryMatches = <String, String?>{
    for (final c in proposedCategories)
      c.name: _match([
        for (final x in categories)
          if (x.type ==
              (c.isIncome ? CategoryType.income : CategoryType.expense).name)
            (x.id, x.name),
      ], c.name),
  };

  final existingIds = {for (final t in transactions) t.id};
  final importedIds = <String>{
    for (final e in backup.entries)
      if (existingIds.contains(e.id)) e.id,
    for (final t in backup.transfers)
      if (existingIds.contains(_outId(t.id))) t.id,
  };
  final known = [
    for (final t in transactions)
      if (t.source == TransactionSource.imported.name &&
          !t.id.startsWith('imp-mm-'))
        KnownOperation(t.accountId, t.date, t.amount, t.label),
  ];
  final balances = {
    for (final a in accounts)
      a.id: (await accountRepository.watchBalance(a.id).first).cents,
  };
  return LegacyImportPreview(
    backup: backup,
    accountMatches: accountMatches,
    categoryMatches: categoryMatches,
    importedIds: importedIds,
    balances: balances,
    known: known,
  );
}

/// Creates the new accounts and categories and writes the operations, all in
/// one transaction. A created account ends on the old app's balance; an
/// existing one only when [LegacyImportChoices.adjustOpeningBalance] is set.
Future<ImportResult> applyLegacyImport(
  Ref ref,
  LegacyImportPreview preview,
  LegacyImportChoices choices,
) {
  final accountRepository = ref.read(accountRepositoryProvider);
  final categoryRepository = ref.read(categoryRepositoryProvider);
  final transactionRepository = ref.read(transactionRepositoryProvider);
  final backup = preview.backup;
  final skipped = preview.skippedFor(choices.accounts);

  return accountRepository.inTransaction(() async {
    final accountIds = <String, String>{};
    final adjusted = <LegacyAccount, String>{};
    for (final legacy in backup.accounts) {
      final name = legacy.name;
      if (!preview.accountMatches.containsKey(name)) continue;
      final chosen = choices.accounts.containsKey(name)
          ? choices.accounts[name]
          : preview.accountMatches[name];
      if (chosen != null) {
        accountIds[legacy.uid] = chosen;
        if (choices.adjustOpeningBalance) adjusted[legacy] = chosen;
        continue;
      }
      final account = Account(
        id: _uuid.v4(),
        name: name,
        shortName: name,
        number: '0000',
        kind: legacy.isSavings ? AccountKind.savings : AccountKind.current,
        colorRef: ColorRef.custom(legacy.colorArgb),
        openingBalance: Money(
          legacy.balance - preview.movesFor(name, choices.accounts),
        ),
      );
      await accountRepository.add(account);
      accountIds[legacy.uid] = account.id;
    }

    final categoryIds = <String, String>{};
    for (final c in backup.categories) {
      if (!preview.categoryMatches.containsKey(c.name)) continue;
      final chosen = choices.categories.containsKey(c.name)
          ? choices.categories[c.name]
          : preview.categoryMatches[c.name];
      if (chosen != null) {
        categoryIds[c.uid] = chosen;
        continue;
      }
      final category = Category(
        id: _uuid.v4(),
        type: c.isIncome ? CategoryType.income : CategoryType.expense,
        name: c.name,
        iconId: _legacyIcon(c.icon),
        colorRef: ColorRef.custom(c.colorArgb),
        monthlyBudget: c.monthlyLimit == null ? null : Money(c.monthlyLimit!),
        archived: c.isArchived,
      );
      await categoryRepository.upsert(category);
      categoryIds[c.uid] = category.id;
    }

    var imported = 0;
    for (final e in backup.entries) {
      if (skipped.contains(e.id)) continue;
      final accountId = accountIds[e.accountUid];
      if (accountId == null) continue;
      await transactionRepository.add(
        Transaction(
          id: e.id,
          accountId: accountId,
          date: e.date,
          amount: Money(e.amount),
          categoryId: categoryIds[e.categoryUid],
          label: e.comment,
          source: TransactionSource.imported,
        ),
      );
      imported++;
    }
    for (final t in backup.transfers) {
      if (skipped.contains(t.id)) continue;
      final out = accountIds[t.fromAccountUid];
      final inn = accountIds[t.toAccountUid];
      if (out == null || inn == null) continue;
      for (final (id, account, cents) in [
        (_outId(t.id), out, -t.fromAmount),
        (_inId(t.id), inn, t.toAmount),
      ]) {
        await transactionRepository.add(
          Transaction(
            id: id,
            accountId: account,
            date: t.date,
            amount: Money(cents),
            label: t.comment,
            source: TransactionSource.imported,
            transferId: t.id,
          ),
        );
      }
      imported++;
    }

    final scheduledRepository = ref.read(scheduledPaymentRepositoryProvider);
    final knownPayments = {
      for (final p in await scheduledRepository.getAll()) p.id,
    };
    final now = ref.read(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);
    for (final s in backup.scheduled) {
      final id = s.id;
      if (!s.enabled && !choices.includeDisabledScheduled) continue;
      if (knownPayments.contains(id)) continue;
      final accountId = accountIds[s.accountUid];
      if (accountId == null) continue;
      final categoryUid = s.categoryUid;
      await scheduledRepository.upsert(
        ScheduledPayment(
          id: id,
          accountId: accountId,
          amount: Money(s.amount),
          categoryId: categoryUid == null ? null : categoryIds[categoryUid],
          label: s.label,
          kind: s.amount < 0
              ? ScheduledPaymentKind.bill
              : ScheduledPaymentKind.income,
          recurrence: Recurrence(
            start: s.start,
            interval: _legacyInterval(s.period),
            end: s.end == null
                ? const RecurrenceEnd.never()
                : RecurrenceEnd.until(s.end!),
          ),
          materializedThrough: today,
        ),
      );
    }

    for (final MapEntry(key: legacy, value: id) in adjusted.entries) {
      final existing = await accountRepository.getById(id);
      if (existing == null) continue;
      final present = await accountRepository.watchBalance(id).first;
      await accountRepository.update(
        Account(
          id: id,
          name: existing.name,
          shortName: existing.shortName,
          number: existing.number,
          kind: existing.kind,
          colorRef: existing.colorRef,
          openingBalance:
              existing.openingBalance + (Money(legacy.balance) - present),
          bankAccountUid: existing.bankAccountUid,
          monthlyBudget: existing.monthlyBudget,
          people: existing.people,
          myPersonId: existing.myPersonId,
        ),
      );
    }
    return ImportResult(imported: imported);
  });
}

/// The picked file, parsed, with its preview: a spreadsheet's or a backup's.
class ImportSession {
  const ImportSession({required this.fileName, this.preview, this.legacy});

  final String fileName;
  final ImportPreview? preview;
  final LegacyImportPreview? legacy;
}

/// Lets the user pick a file and previews it by its content (workbook, then
/// legacy backup); null when cancelled, a [SpreadsheetFormatError] when it is
/// neither. Writes nothing.
final importSessionProvider = FutureProvider.autoDispose<ImportSession?>((
  ref,
) async {
  final picked = await ref
      .read(fileGatewayProvider)
      .pickFile(extensions: const []);
  if (picked == null) return null;
  final useCaseRef = ref.read(useCaseRefProvider);
  try {
    final file = parseSpreadsheet(picked.bytes);
    return ImportSession(
      fileName: picked.name,
      preview: await previewImport(useCaseRef, file),
    );
  } on SpreadsheetFormatError {
    try {
      final backup = readLegacyBackup(picked.bytes);
      return ImportSession(
        fileName: picked.name,
        legacy: await previewLegacyImport(useCaseRef, backup),
      );
    } on LegacyBackupFormatError {
      throw const SpreadsheetFormatError('unrecognised file');
    }
  }
});
