import 'package:budget/application/backup.dart';
import 'package:budget/application/categories.dart';
import 'package:budget/application/forecast.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/application/scheduled.dart';
import 'package:budget/application/sync.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/history.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/backup_fixtures.dart';
import '../helpers/bank_fixtures.dart';
import '../helpers/learned_rules.dart';
import '../helpers/pump_app.dart';
import '../helpers/sync_setup.dart';

final _exportClock = FixedClock(DateTime.utc(2026, 11, 27, 10));

String _v1() => backupV1Json();

String _edited(void Function(Map<String, dynamic> json) edit) =>
    editedBackupJson(edit);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late ProviderContainer container;

  ProviderContainer containerOn(
    AppDatabase database, {
    FakeBankSource? source,
  }) {
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(database),
        clockProvider.overrideWithValue(_exportClock),
        if (source != null) bankSourceProvider.overrideWithValue(source),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<String> export(ProviderContainer c) async =>
      BackupCodec.encode(await exportBackup(c.read(useCaseRefProvider)));

  Future<void> restore(ProviderContainer c, String json) =>
      restoreBackup(c.read(useCaseRefProvider), BackupCodec.decode(json));

  tearDown(() => db.close());

  group('with the demo data', () {
    setUp(() async {
      db = await demoDatabase();
      container = containerOn(db);
    });

    test('v1.json reads without error', () {
      final data = BackupCodec.decode(_v1());

      expect(data.accounts, hasLength(3));
      expect(data.categories, hasLength(11));
      expect(data.transactions, hasLength(23));
      expect(data.scheduledPayments, hasLength(12));
      expect(data.exportedAt, '2026-11-27T10:00:00+00:00');
    });

    test('restoring v1.json on an empty database then exporting gives '
        'v1.json back', () async {
      final empty = AppDatabase(NativeDatabase.memory());
      addTearDown(empty.close);
      final c = containerOn(empty);

      await restore(c, _v1());

      // The version of the app is the one that writes the file.
      expect(
        await export(c),
        _v1().replaceFirst('"app": "0.1.0"', '"app": "$appVersion"'),
      );
    });

    test('version 2 is refused (NewerVersion), database '
        'unchanged', () async {
      final before = await export(container);

      expect(
        () => BackupCodec.decode(_edited((j) => j['version'] = 2)),
        throwsA(isA<NewerVersion>()),
      );

      expect(await export(container), before);
    });

    test('an unknown format is refused', () async {
      expect(
        () => BackupCodec.decode(_edited((j) => j['format'] = 'other')),
        throwsA(isA<NotABackup>()),
      );
      expect(() => BackupCodec.decode('not json'), throwsA(isA<NotABackup>()));
    });

    test('an operation on a missing account is refused, nothing is '
        'written', () async {
      final before = await export(container);
      final json = _edited((j) {
        ((j['transactions'] as List<dynamic>)[0]
                as Map<String, dynamic>)['accountId'] =
            'acc-ghost';
      });

      expect(
        () => BackupCodec.decode(json),
        throwsA(isA<MissingReference>().having((e) => e.id, 'id', 'acc-ghost')),
      );

      expect(await export(container), before);
    });

    test('an operation on a missing category is refused', () async {
      final json = _edited((j) {
        ((j['transactions'] as List<dynamic>)[0]
                as Map<String, dynamic>)['categoryId'] =
            'cat-ghost';
      });

      expect(
        () => BackupCodec.decode(json),
        throwsA(isA<MissingReference>().having((e) => e.id, 'id', 'cat-ghost')),
      );
    });

    test('a scheduled payment on a missing account is refused', () async {
      final json = _edited((j) {
        ((j['scheduledPayments'] as List<dynamic>)[0]
                as Map<String, dynamic>)['accountId'] =
            'acc-ghost';
      });

      expect(
        () => BackupCodec.decode(json),
        throwsA(isA<MissingReference>().having((e) => e.id, 'id', 'acc-ghost')),
      );
    });

    test('a transfer with three legs is refused', () async {
      final json = _edited((j) {
        for (var i = 0; i < 3; i++) {
          ((j['transactions'] as List<dynamic>)[i]
                  as Map<String, dynamic>)['transferId'] =
              'trf-three';
        }
      });

      expect(
        () => BackupCodec.decode(json),
        throwsA(
          isA<IncompleteTransfer>().having(
            (e) => e.transferId,
            'transferId',
            'trf-three',
          ),
        ),
      );
    });

    test('restoring replaces every table: the 2-operation backup leaves '
        'only 2 operations', () async {
      final json = _edited((j) {
        j['transactions'] = (j['transactions'] as List<dynamic>)
            .take(2)
            .toList();
        j['scheduledPayments'] = <dynamic>[];
      });

      await restore(container, json);

      final rows = await db.select(db.transactions).get();
      expect(rows.map((r) => r.id).toSet(), {'tx-01', 'tx-02'});
      expect(await db.select(db.scheduledPayments).get(), isEmpty);
    });
  });

  group('round trip on a database filled in every table', () {
    late AppDatabase restored;
    late String exported;
    late DateTime startDateBefore;

    Future<List<List<Object?>>> tables(AppDatabase d) async => [
      await d.select(d.accounts).get(),
      await d.select(d.categories).get(),
      await d.select(d.transactions).get(),
      await d.select(d.scheduledPayments).get(),
      await d.select(d.annualHabits).get(),
      await d.select(d.settings).get(),
      await d.select(d.learnedRules).get(),
      await d.select(d.bankTransactions).get(),
      await d.select(d.reconciliationItems).get(),
      await d.select(d.syncState).get(),
    ];

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await seedDemoWithHistory(db);
      await dropMockupHistoryEntries(db);
      final source = FakeBankSource(
        transactions: loadBankFixture('five_cases'),
      );
      container = containerOn(db, source: source);

      // Manual entries the five bank cases reconcile against.
      for (final (id, day, cents, cat, label) in [
        ('man-bis', 25, -4500, 'restaurants', 'Le Petit Bis'),
        ('man-music', 24, -1099, 'subscriptions', 'Musique'),
        ('man-hair', 20, -2500, 'health', 'Coiffeur'),
      ]) {
        await db.customStatement(
          'INSERT INTO transactions (id, account_id, date, amount, '
          'category_id, label, source) VALUES (?, ?, ?, ?, ?, ?, ?)',
          [
            id,
            'acc-current',
            DateTime(2026, 11, day).millisecondsSinceEpoch ~/ 1000,
            cents,
            'cat-$cat',
            label,
            'manual',
          ],
        );
      }
      await container.read(runSyncProvider)();
      // Two balance gap items and one learned rule.
      await container.read(bankSyncRepositoryProvider).replaceOpenItems(const [
        BalanceGapItem(
          accountId: 'acc-current',
          bankBalance: Money(206402),
          appBalance: Money(214862),
        ),
        BalanceGapItem(
          accountId: 'acc-joint',
          bankBalance: Money(10000),
          appBalance: Money(12000),
        ),
      ]);
      await insertRule(
        db,
        const LearnedRule(
          pattern: 'PAYPAL *SPOTIFY*',
          categoryId: 'cat-subscriptions',
        ),
      );
      // A disabled habit, a materialized scheduled payment, an empty
      // candidate list, a bank account uid and a custom colour.
      final habits = await container.read(annualHabitsProvider.future);
      final blackFriday = habits.firstWhere(
        (h) => h.habit.label == 'Black Friday',
      );
      await container
          .read(annualHabitRepositoryProvider)
          .setEnabled(blackFriday.habit.key, enabled: false);
      await materializeDueOccurrences(
        container.read(useCaseRefProvider),
        DateTime(2026, 12, 1),
      );
      await container
          .read(settingsRepositoryProvider)
          .set('syncOnLaunch', 'false');
      await db.customStatement(
        "UPDATE reconciliation_items SET candidate_ids = '' WHERE key = "
        "'gap:acc-joint'",
      );
      await db.customStatement(
        "UPDATE accounts SET bank_account_uid = 'uid-1' WHERE id = 'acc-joint'",
      );
      await db.customStatement(
        'UPDATE categories SET color_index = NULL, color_argb = 4291278576 '
        "WHERE id = 'cat-groceries'",
      );

      exported = await export(container);
      final materialized = await (db.select(
        db.scheduledPayments,
      )..where((p) => p.materializedThrough.isNotNull())).get();
      expect(materialized, isNotEmpty);
      expect(materialized.first.anchorDate, isNotNull);
      startDateBefore = materialized.first.startDate;

      restored = AppDatabase(NativeDatabase.memory());
      addTearDown(restored.close);
    });

    test('the filled database really has a row in every table', () async {
      for (final rows in await tables(db)) {
        expect(rows, isNotEmpty);
      }
      expect(
        await (db.select(
          db.reconciliationItems,
        )..where((i) => i.candidateIds.equals(''))).get(),
        hasLength(1),
      );
    });

    test('export, restore on an empty database, export: same JSON and same '
        'rows table by table', () async {
      final other = containerOn(restored);

      await restore(other, exported);

      expect(await export(other), exported);
      final before = await tables(db);
      final after = await tables(restored);
      for (var i = 0; i < before.length; i++) {
        expect(after[i], unorderedEquals(before[i]), reason: 'table #$i');
      }
    });

    test('a materialized payment keeps its next due date (startDate) and '
        'its anchor', () async {
      await restore(containerOn(restored), exported);

      final rows = await (restored.select(
        restored.scheduledPayments,
      )..where((p) => p.materializedThrough.isNotNull())).get();
      expect(rows.map((r) => r.startDate), contains(startDateBefore));
      final original = await (db.select(
        db.scheduledPayments,
      )..where((p) => p.materializedThrough.isNotNull())).get();
      expect(
        {for (final r in rows) r.id: (r.startDate, r.anchorDate)},
        {for (final r in original) r.id: (r.startDate, r.anchorDate)},
      );
    });

    test('an empty candidateIds list comes back as the empty string', () async {
      await restore(containerOn(restored), exported);

      final rows = await (restored.select(
        restored.reconciliationItems,
      )..where((i) => i.candidateIds.equals(''))).get();
      expect(rows, hasLength(1));
    });

    test('restoring over the filled database replaces, not merges', () async {
      final json = _edited((j) {
        j['transactions'] = (j['transactions'] as List<dynamic>)
            .take(2)
            .toList();
        // The demo's bank history is in the file too: the replaced database
        // must lose it only because the file holds none.
        j['bankTransactions'] = <dynamic>[];
      });

      await restore(container, json);

      expect(await db.select(db.transactions).get(), hasLength(2));
      expect(await db.select(db.bankTransactions).get(), isEmpty);
      expect(await db.select(db.learnedRules).get(), isEmpty);
      expect(await db.select(db.annualHabits).get(), isEmpty);
    });
  });
}
