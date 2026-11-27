import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../domain/import/spreadsheet_parser.dart';
import '../domain/model/account.dart';
import '../domain/model/category.dart';
import '../domain/model/color_ref.dart';
import '../domain/model/transaction.dart';
import '../domain/model/transaction_source.dart';
import '../domain/money.dart';
import '../domain/reconciliation/reconciliation.dart';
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
        kind: AccountKind.current,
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

/// The picked file, parsed, with its preview.
class ImportSession {
  const ImportSession({required this.fileName, required this.preview});

  final String fileName;
  final ImportPreview preview;
}

/// Lets the user pick a spreadsheet and previews it; null when cancelled, a
/// [SpreadsheetFormatError] when it cannot be read. Writes nothing.
final importSessionProvider = FutureProvider.autoDispose<ImportSession?>((
  ref,
) async {
  final picked = await ref
      .read(fileGatewayProvider)
      .pickFile(extensions: const ['xlsx']);
  if (picked == null) return null;
  final file = parseSpreadsheet(picked.bytes);
  final preview = await previewImport(ref.read(useCaseRefProvider), file);
  return ImportSession(fileName: picked.name, preview: preview);
});
