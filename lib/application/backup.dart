import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/database.dart';
import '../domain/backup/backup_codec.dart';
import 'providers.dart';

/// Version of the app written in the file (keep in step with `pubspec.yaml`).
const appVersion = '0.1.0';

String _two(int n) => n.toString().padLeft(2, '0');

String _day(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${_two(d.month)}-${_two(d.day)}';

String _timestamp(DateTime t) {
  final offset = t.timeZoneOffset;
  final minutes = offset.inMinutes.abs();
  final sign = offset.isNegative ? '-' : '+';
  return '${_day(t)}T${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}'
      '$sign${_two(minutes ~/ 60)}:${_two(minutes % 60)}';
}

Map<String, Object?> _color(int? index, int? argb) =>
    argb != null ? {'argb': argb} : {'palette': index ?? 0};

Map<String, Object?> _end(ScheduledPaymentRow r) => switch (r.endKind) {
  'until' => {'kind': 'until', 'date': _day(r.endUntil!)},
  'count' => {'kind': 'count', 'count': r.endCount},
  _ => {'kind': 'never'},
};

Map<String, String> _sorted(Map<String, String> m) =>
    Map.fromEntries(m.entries.toList()..sort((a, b) => a.key.compareTo(b.key)));

/// Reads every table into a [BackupData], sections sorted by id.
Future<BackupData> exportBackup(Ref ref) async {
  final db = ref.read(databaseProvider);
  final now = ref.read(clockProvider).now();

  final accounts = await db.select(db.accounts).get();
  final categories = await db.select(db.categories).get();
  final transactions = await db.select(db.transactions).get();
  final scheduled = await db.select(db.scheduledPayments).get();
  final habits = await db.select(db.annualHabits).get();
  final settings = await db.select(db.settings).get();
  final rules = await db.select(db.learnedRules).get();
  final bankTransactions = await db.select(db.bankTransactions).get();
  final items = await db.select(db.reconciliationItems).get();
  final syncState = await db.select(db.syncState).get();

  List<R> sortedBy<T, R>(
    List<T> rows,
    String Function(T) key,
    R Function(T) f,
  ) => (List<T>.of(
    rows,
  )..sort((a, b) => key(a).compareTo(key(b)))).map(f).toList();

  return BackupData(
    exportedAt: _timestamp(now),
    app: appVersion,
    accounts: sortedBy<AccountRow, Map<String, Object?>>(
      accounts,
      (r) => r.id,
      (r) => {
        'id': r.id,
        'name': r.name,
        'shortName': r.shortName,
        'number': r.number,
        'kind': r.kind,
        'color': _color(r.colorIndex, r.colorArgb),
        'openingBalanceCents': r.openingBalance,
        'bankAccountUid': r.bankAccountUid,
      },
    ),
    categories: sortedBy<CategoryRow, Map<String, Object?>>(
      categories,
      (r) => r.id,
      (r) => {
        'id': r.id,
        'type': r.type,
        'name': r.name,
        'icon': r.iconId,
        'color': _color(r.colorIndex, r.colorArgb),
        'monthlyBudgetCents': r.monthlyBudget,
        'archived': r.archived,
      },
    ),
    transactions: sortedBy<TransactionRow, Map<String, Object?>>(
      transactions,
      (r) => r.id,
      (r) => {
        'id': r.id,
        'accountId': r.accountId,
        'date': _day(r.date),
        'amountCents': r.amount,
        'categoryId': r.categoryId,
        'label': r.label,
        'source': r.source,
        'transferId': r.transferId,
        'scheduledPaymentId': r.scheduledPaymentId,
        'bankReference': r.bankReference,
      },
    ),
    scheduledPayments: sortedBy<ScheduledPaymentRow, Map<String, Object?>>(
      scheduled,
      (r) => r.id,
      (r) => {
        'id': r.id,
        'accountId': r.accountId,
        'amountCents': r.amount,
        'categoryId': r.categoryId,
        'label': r.label,
        'kind': r.kind,
        'recurrence': {
          'start': _day(r.anchorDate ?? r.startDate),
          'every': r.intervalN,
          'unit': r.intervalUnit,
          'end': _end(r),
        },
        'toAccountId': r.toAccountId,
        'materializedThrough': r.materializedThrough == null
            ? null
            : _day(r.materializedThrough!),
      },
    ),
    annualHabits: sortedBy<AnnualHabitRow, Map<String, Object?>>(
      habits,
      (r) => r.key,
      (r) => {'key': r.key, 'enabled': r.enabled},
    ),
    settings: _sorted({for (final r in settings) r.key: r.value}),
    learnedRules: sortedBy<LearnedRuleRow, Map<String, Object?>>(
      rules,
      (r) => r.pattern,
      (r) => {'pattern': r.pattern, 'categoryId': r.categoryId},
    ),
    bankTransactions: sortedBy<BankTransactionRow, Map<String, Object?>>(
      bankTransactions,
      (r) => r.id,
      (r) => {
        'id': r.id,
        'accountId': r.accountId,
        'reference': r.reference,
        'bookingDate': _day(r.bookingDate),
        'amountCents': r.amount,
        'rawLabel': r.rawLabel,
        'status': r.status,
      },
    ),
    reconciliationItems: sortedBy<ReconciliationItemRow, Map<String, Object?>>(
      items,
      (r) => r.key,
      (r) => {
        'key': r.key,
        'kind': r.kind,
        'bankId': r.bankId,
        'bankId2': r.bankId2,
        'manualId': r.manualId,
        'candidateIds': r.candidateIds?.split(','),
        'suggestedCategoryId': r.suggestedCategoryId,
        'status': r.status,
        'decision': r.decision,
      },
    ),
    syncState: _sorted({for (final r in syncState) r.key: r.value}),
  );
}

/// The file the user is about to save: name, JSON text and the data behind it.
class BackupExport {
  const BackupExport({
    required this.fileName,
    required this.json,
    required this.data,
  });

  final String fileName;
  final String json;
  final BackupData data;
}

/// Builds the export from the current database and `Clock`.
final backupExportProvider = FutureProvider.autoDispose<BackupExport>((
  ref,
) async {
  final data = await exportBackup(ref);
  final now = ref.read(clockProvider).now();
  return BackupExport(
    fileName: 'budget-${_day(now)}.json',
    json: BackupCodec.encode(data),
    data: data,
  );
});

/// Saves [export] through the system picker; false when the user cancelled.
Future<bool> saveBackup(Ref ref, BackupExport export) => ref
    .read(fileGatewayProvider)
    .saveFile(
      suggestedName: export.fileName,
      bytes: utf8.encode(export.json),
      mimeType: 'application/json',
    );
