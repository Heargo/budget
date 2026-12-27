import 'dart:convert';

import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/database.dart';
import '../domain/backup/backup_codec.dart';
import '../domain/budget_error.dart';
import '../domain/model/scheduled_payment.dart';
import '../domain/money.dart';
import '../domain/recurrence/recurrence.dart';
import 'accounts.dart';
import 'auto_backup.dart';
import 'dashboard/account_filter.dart';
import 'dashboard/month_summary.dart';
import 'forecast.dart';
import 'palette.dart';
import 'providers.dart';
import 'settings.dart';
import 'sharing.dart';
import 'stats.dart';
import 'sync.dart';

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

  // Accounts and categories are exported in display order: the position in
  // the file is the order restored.
  final accounts = await (db.select(
    db.accounts,
  )..orderBy([(r) => OrderingTerm.asc(r.sortOrder)])).get();
  final categories = await (db.select(
    db.categories,
  )..orderBy([(r) => OrderingTerm.asc(r.sortOrder)])).get();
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

  List<R> inOrder<T, R>(List<T> rows, R Function(T) f) => rows.map(f).toList();

  return BackupData(
    exportedAt: _timestamp(now),
    app: appVersion,
    accounts: inOrder<AccountRow, Map<String, Object?>>(
      accounts,
      (r) => {
        'id': r.id,
        'name': r.name,
        'shortName': r.shortName,
        'number': r.number,
        'kind': r.kind,
        'color': _color(r.colorIndex, r.colorArgb),
        'openingBalanceCents': r.openingBalance,
        'bankAccountUid': r.bankAccountUid,
        if (r.monthlyBudget != null) 'monthlyBudgetCents': r.monthlyBudget,
        if (r.people != null) 'people': jsonDecode(r.people!),
        if (r.myPersonId != null) 'myPersonId': r.myPersonId,
      },
    ),
    categories: inOrder<CategoryRow, Map<String, Object?>>(
      categories,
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
        if (r.personId != null) 'personId': r.personId,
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
        'active': r.active,
        if (r.shiftFrom != null && r.shiftTo != null) ...{
          'shiftFrom': _day(r.shiftFrom!),
          'shiftTo': _day(r.shiftTo!),
        },
        if (r.personId != null) 'personId': r.personId,
      },
    ),
    annualHabits: sortedBy<AnnualHabitRow, Map<String, Object?>>(
      habits,
      (r) => r.key,
      (r) => {'key': r.key, 'state': r.state},
    ),
    settings: _sorted({
      for (final r in settings)
        if (!autoBackupDeviceKeys.contains(r.key)) r.key: r.value,
    }),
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
        if (r.isEntryReference != null) 'isEntryReference': r.isEntryReference,
      },
    ),
    reconciliationItems: sortedBy<ReconciliationItemRow, Map<String, Object?>>(
      items,
      (r) => r.key,
      (r) => {
        'key': r.key,
        'kind': r.kind,
        'bankId': r.bankId,
        'candidateIds': r.candidateIds?.split(','),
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

/// What the restore sheet shows: the chosen file and what it would replace.
class RestorePreview {
  const RestorePreview({required this.data, required this.currentOperations});

  final BackupData data;
  final int currentOperations;
}

/// Lets the user pick a backup and validates it; null when cancelled, a
/// [BackupError] when the file cannot be restored. Writes nothing.
final restorePreviewProvider = FutureProvider.autoDispose<RestorePreview?>((
  ref,
) async {
  final file = await ref
      .read(fileGatewayProvider)
      .pickFile(extensions: const ['json']);
  if (file == null) return null;
  final String text;
  try {
    text = utf8.decode(file.bytes);
  } on FormatException {
    throw const NotABackup();
  }
  final data = BackupCodec.decode(text);
  final db = ref.read(databaseProvider);
  final operations = await db.select(db.transactions).get();
  return RestorePreview(data: data, currentOperations: operations.length);
});

Value<int?> _index(Object? color) =>
    Value((color! as Map<String, Object?>)['palette'] as int?);

Value<int?> _argb(Object? color) =>
    Value((color! as Map<String, Object?>)['argb'] as int?);

DateTime? _optDay(Object? s) =>
    s == null ? null : BackupCodec.parseDay(s as String);

/// Replaces every table with [data] in one transaction: all or nothing.
Future<void> restoreBackup(Ref ref, BackupData data) async {
  final db = ref.read(databaseProvider);
  // Old data must not come back to the other phone.
  if (await ref.read(sharingRepositoryProvider).read() != null) {
    await ref.read(sharingProvider).stop();
  }
  await db.transaction(() async {
    await db.delete(db.shares).go();
    await db.delete(db.shareTouches).go();
    await db.delete(db.transactions).go();
    await db.delete(db.scheduledPayments).go();
    await db.delete(db.bankTransactions).go();
    await db.delete(db.reconciliationItems).go();
    await db.delete(db.learnedRules).go();
    await db.delete(db.annualHabits).go();
    await db.delete(db.settings).go();
    await db.delete(db.syncState).go();
    await db.delete(db.categories).go();
    await db.delete(db.accounts).go();

    // The position in the file is the display order.
    for (final (index, a) in data.accounts.indexed) {
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: a['id']! as String,
              name: a['name']! as String,
              shortName: a['shortName']! as String,
              number: a['number']! as String,
              kind: a['kind']! as String,
              colorIndex: _index(a['color']),
              colorArgb: _argb(a['color']),
              openingBalance: a['openingBalanceCents']! as int,
              bankAccountUid: Value(a['bankAccountUid'] as String?),
              monthlyBudget: Value(a['monthlyBudgetCents'] as int?),
              sortOrder: Value(index),
              people: Value(
                a['people'] == null ? null : jsonEncode(a['people']),
              ),
              myPersonId: Value(a['myPersonId'] as String?),
            ),
          );
    }
    for (final (index, c) in data.categories.indexed) {
      await db
          .into(db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: c['id']! as String,
              type: c['type']! as String,
              name: c['name']! as String,
              iconId: c['icon']! as String,
              colorIndex: _index(c['color']),
              colorArgb: _argb(c['color']),
              monthlyBudget: Value(c['monthlyBudgetCents'] as int?),
              archived: Value(c['archived']! as bool),
              sortOrder: Value(index),
            ),
          );
    }
    for (final t in data.transactions) {
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: t['id']! as String,
              accountId: t['accountId']! as String,
              date: BackupCodec.parseDay(t['date']! as String),
              amount: t['amountCents']! as int,
              categoryId: Value(t['categoryId'] as String?),
              label: t['label']! as String,
              source: t['source']! as String,
              transferId: Value(t['transferId'] as String?),
              scheduledPaymentId: Value(t['scheduledPaymentId'] as String?),
              bankReference: Value(t['bankReference'] as String?),
              personId: Value(t['personId'] as String?),
            ),
          );
    }
    for (final p in data.scheduledPayments) {
      final r = p['recurrence']! as Map<String, Object?>;
      final end = r['end']! as Map<String, Object?>;
      final start = BackupCodec.parseDay(r['start']! as String);
      final through = _optDay(p['materializedThrough']);
      final recurrence = Recurrence(
        start: start,
        interval: Interval(
          r['every']! as int,
          IntervalUnit.values.byName(r['unit']! as String),
        ),
        end: switch (end['kind']) {
          'until' => RecurrenceEnd.until(
            BackupCodec.parseDay(end['date']! as String),
          ),
          'count' => RecurrenceEnd.count(end['count']! as int),
          _ => const RecurrenceEnd.never(),
        },
      );
      // Same split as the repository: once materialized, `startDate` holds
      // the next due date and `anchorDate` the recurrence start.
      final nextDue = through == null
          ? null
          : ScheduledPayment(
              id: p['id']! as String,
              accountId: p['accountId']! as String,
              amount: Money(p['amountCents']! as int),
              label: p['label']! as String,
              kind: ScheduledPaymentKind.values.byName(p['kind']! as String),
              recurrence: recurrence,
              materializedThrough: through,
            ).originalNextDue;
      await db
          .into(db.scheduledPayments)
          .insert(
            ScheduledPaymentsCompanion.insert(
              id: p['id']! as String,
              accountId: p['accountId']! as String,
              amount: p['amountCents']! as int,
              categoryId: Value(p['categoryId'] as String?),
              label: p['label']! as String,
              kind: p['kind']! as String,
              startDate: through == null ? start : (nextDue ?? start),
              anchorDate: Value(through == null ? null : start),
              materializedThrough: Value(through),
              intervalN: r['every']! as int,
              intervalUnit: r['unit']! as String,
              endKind: end['kind']! as String,
              endUntil: Value(_optDay(end['date'])),
              endCount: Value(end['count'] as int?),
              toAccountId: Value(p['toAccountId'] as String?),
              active: Value(p['active'] as bool? ?? true),
              shiftFrom: Value(_optDay(p['shiftFrom'])),
              shiftTo: Value(_optDay(p['shiftTo'])),
              personId: Value(p['personId'] as String?),
            ),
          );
    }
    for (final h in data.annualHabits) {
      await db
          .into(db.annualHabits)
          .insert(
            AnnualHabitsCompanion.insert(
              key: h['key']! as String,
              state: _habitState(h),
            ),
          );
    }
    for (final e in data.settings.entries) {
      await db
          .into(db.settings)
          .insert(SettingsCompanion.insert(key: e.key, value: e.value));
    }
    for (final r in data.learnedRules) {
      await db
          .into(db.learnedRules)
          .insert(
            LearnedRulesCompanion.insert(
              pattern: r['pattern']! as String,
              categoryId: r['categoryId']! as String,
            ),
          );
    }
    for (final b in data.bankTransactions) {
      await db
          .into(db.bankTransactions)
          .insert(
            BankTransactionsCompanion.insert(
              id: b['id']! as String,
              accountId: b['accountId']! as String,
              reference: b['reference']! as String,
              bookingDate: BackupCodec.parseDay(b['bookingDate']! as String),
              amount: b['amountCents']! as int,
              rawLabel: b['rawLabel']! as String,
              status: Value(b['status']! as String),
              isEntryReference: Value(b['isEntryReference'] as bool?),
            ),
          );
    }
    for (final i in data.reconciliationItems) {
      await db
          .into(db.reconciliationItems)
          .insert(
            ReconciliationItemsCompanion.insert(
              key: i['key']! as String,
              kind: i['kind']! as String,
              bankId: Value(i['bankId'] as String?),
              candidateIds: Value(
                (i['candidateIds'] as List<Object?>?)?.join(','),
              ),
              status: i['status']! as String,
              decision: Value(i['decision'] as String?),
            ),
          );
    }
    for (final e in data.syncState.entries) {
      await db
          .into(db.syncState)
          .insert(SyncStateCompanion.insert(key: e.key, value: e.value));
    }
  });

  ref
    ..invalidate(openItemsProvider)
    ..invalidate(lastSyncProvider)
    ..invalidate(rulesProvider)
    ..invalidate(annualHabitsProvider)
    ..invalidate(monthForecastProvider)
    ..invalidate(monthSummaryProvider)
    ..invalidate(evolutionProvider)
    ..invalidate(categoryBreakdownProvider)
    ..invalidate(seasonProvider)
    ..invalidate(trendProvider)
    ..invalidate(paletteProvider)
    ..invalidate(syncOnLaunchProvider)
    ..invalidate(biometricLockProvider)
    ..invalidate(autoBackupSettingsProvider)
    ..invalidate(selectedAccountProvider)
    ..invalidate(accountFilterProvider);
}

/// State of a backed-up habit: `state`, or the boolean `enabled` of old files.
String _habitState(Map<String, Object?> h) =>
    (h['state'] as String?) ??
    ((h['enabled']! as bool) ? 'enabled' : 'disabled');
