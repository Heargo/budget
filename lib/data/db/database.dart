import 'package:drift/drift.dart';

part 'database.g.dart';

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get shortName => text()();
  TextColumn get number => text()();
  TextColumn get kind => text()();
  IntColumn get colorIndex => integer().nullable()();
  IntColumn get colorArgb => integer().nullable()();
  IntColumn get openingBalance => integer()();
  TextColumn get bankAccountUid => text().nullable()();
  IntColumn get monthlyBudget => integer().nullable()();

  /// Position chosen by the user (ascending).
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// The persons of a joint account, as JSON `[{"id", "name"}]`.
  TextColumn get people => text().nullable()();
  TextColumn get myPersonId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get type => text()();
  TextColumn get name => text()();
  TextColumn get iconId => text()();
  IntColumn get colorIndex => integer().nullable()();
  IntColumn get colorArgb => integer().nullable()();
  IntColumn get monthlyBudget => integer().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// Position chosen by the user within its type (ascending).
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TransactionRow')
class Transactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  DateTimeColumn get date => dateTime()();
  IntColumn get amount => integer()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get label => text()();
  TextColumn get source => text()();
  TextColumn get transferId => text().nullable()();
  TextColumn get scheduledPaymentId => text().nullable()();
  TextColumn get bankReference => text().nullable()();
  TextColumn get personId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DataClassName('ScheduledPaymentRow')
class ScheduledPayments extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  IntColumn get amount => integer()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get label => text()();
  TextColumn get kind => text()();
  DateTimeColumn get startDate => dateTime()();
  IntColumn get intervalN => integer()();
  TextColumn get intervalUnit => text()();
  TextColumn get endKind => text()();
  DateTimeColumn get endUntil => dateTime().nullable()();
  IntColumn get endCount => integer().nullable()();
  TextColumn get toAccountId => text().nullable()();

  /// Last occurrence already turned into a transaction.
  DateTimeColumn get materializedThrough => dateTime().nullable()();

  /// False while the payment is paused.
  BoolColumn get active => boolean().withDefault(const Constant(true))();

  /// Recurrence anchor when [startDate] holds the first due date instead.
  DateTimeColumn get anchorDate => dateTime().nullable()();

  /// Original due date of the occurrence moved to [shiftTo], if any.
  DateTimeColumn get shiftFrom => dateTime().nullable()();

  /// New date of the occurrence moved from [shiftFrom].
  DateTimeColumn get shiftTo => dateTime().nullable()();

  TextColumn get personId => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// States of a yearly habit (column `state`).
const habitEnabled = 'enabled';
const habitDisabled = 'disabled';
const habitDeleted = 'deleted';

/// Yearly habits the user switched off or deleted (absent row: enabled).
@DataClassName('AnnualHabitRow')
class AnnualHabits extends Table {
  TextColumn get key => text()();

  /// `enabled`, `disabled` or `deleted`.
  TextColumn get state => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Transactions fetched from the bank; [status] is `pending` or `done`.
/// The reference is unique per account.
@DataClassName('BankTransactionRow')
class BankTransactions extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get reference => text()();
  DateTimeColumn get bookingDate => dateTime()();
  IntColumn get amount => integer()();
  TextColumn get rawLabel => text()();
  TextColumn get status => text().withDefault(const Constant('pending'))();

  /// Null for a line stored before v15.
  BoolColumn get isEntryReference => boolean().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {accountId, reference},
  ];
}

/// Reconciliation items: `open` until the user decides, then `resolved`.
@DataClassName('ReconciliationItemRow')
class ReconciliationItems extends Table {
  TextColumn get key => text()();
  TextColumn get kind => text()();
  TextColumn get bankId => text().nullable()();

  /// Balance gap: the bank and app balances in cents, comma-separated.
  TextColumn get candidateIds => text().nullable()();
  TextColumn get status => text()();
  TextColumn get decision => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DataClassName('LearnedRuleRow')
class LearnedRules extends Table {
  TextColumn get pattern => text()();
  TextColumn get categoryId => text()();

  @override
  Set<Column<Object>> get primaryKey => {pattern};
}

@DataClassName('SyncStateRow')
class SyncState extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// The application journal (`level` and `category` hold enum names).
@DataClassName('LogEntryRow')
class LogEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  DateTimeColumn get timestamp => dateTime()();
  TextColumn get level => text()();
  TextColumn get category => text()();
  TextColumn get message => text()();
}

/// The one account shared with a second phone (ADR 0008); `data` is JSON.
@DataClassName('ShareRow')
class Shares extends Table {
  TextColumn get accountId => text()();
  TextColumn get data => text()();

  @override
  Set<Column<Object>> get primaryKey => {accountId};
}

/// Records of the shared account written since they were last dated: `op:<id>`,
/// `sp:<id>` or `account`, filled by the triggers of [_shareTriggers]. A null
/// [at] is still to be dated.
class ShareTouches extends Table {
  TextColumn get record => text()();
  TextColumn get at => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {record};
}

/// Temporary triggers, set at each opening: every write of a record of the
/// shared account is noted, without reading anything else.
final _shareTriggers = () {
  const shared = '(SELECT account_id FROM shares)';
  String trigger(String table, String event, String row, String record) {
    final when = switch (table) {
      'accounts' => '$row.id IN $shared',
      'transactions' => '$row.account_id IN $shared',
      _ => '$row.account_id IN $shared OR $row.to_account_id IN $shared',
    };
    return 'CREATE TEMP TRIGGER IF NOT EXISTS '
        'share_touch_${table}_${event.toLowerCase()} '
        'AFTER $event ON $table WHEN $when BEGIN '
        // Not OR REPLACE: an upsert firing the trigger would override it.
        'DELETE FROM share_touches WHERE record = $record; '
        'INSERT INTO share_touches (record, at) VALUES ($record, NULL); END';
  }

  return [
    trigger('accounts', 'UPDATE', 'NEW', "'account'"),
    for (final (table, prefix) in [
      ('transactions', 'op:'),
      ('scheduled_payments', 'sp:'),
    ]) ...[
      trigger(table, 'INSERT', 'NEW', "'$prefix' || NEW.id"),
      trigger(table, 'UPDATE', 'NEW', "'$prefix' || NEW.id"),
      trigger(table, 'DELETE', 'OLD', "'$prefix' || OLD.id"),
    ],
  ];
}();

@DriftDatabase(
  tables: [
    BankTransactions,
    ReconciliationItems,
    LearnedRules,
    SyncState,
    Accounts,
    Categories,
    Transactions,
    Settings,
    ScheduledPayments,
    AnnualHabits,
    LogEntries,
    Shares,
    ShareTouches,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Streams stop as soon as their last listener detaches: no pending timer
  /// outlives a screen, so `close()` never waits on one (widget tests).
  AppDatabase(QueryExecutor e)
    : super(DatabaseConnection(e, closeStreamsSynchronously: true));

  @override
  int get schemaVersion => 15;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(scheduledPayments);
        // The table is created in its current shape; migration tests stop
        // at an older version, where `active` does not exist yet.
        if (to < 6) {
          await customStatement(
            'ALTER TABLE scheduled_payments DROP COLUMN active',
          );
        }
        if (to < 13) {
          await customStatement(
            'ALTER TABLE scheduled_payments DROP COLUMN shift_from',
          );
          await customStatement(
            'ALTER TABLE scheduled_payments DROP COLUMN shift_to',
          );
        }
        if (to < 14) {
          await customStatement(
            'ALTER TABLE scheduled_payments DROP COLUMN person_id',
          );
        }
      }
      if (from == 2) {
        await m.addColumn(
          scheduledPayments,
          scheduledPayments.materializedThrough,
        );
        await m.addColumn(scheduledPayments, scheduledPayments.anchorDate);
      }
      if (from < 4) {
        await m.createTable(annualHabits);
        // Created in its current shape; migration tests stop at an older
        // version, where the column is still `enabled`.
        if (to < 7) {
          await customStatement('ALTER TABLE annual_habits DROP COLUMN state');
          await customStatement(
            'ALTER TABLE annual_habits '
            'ADD COLUMN enabled INTEGER NOT NULL DEFAULT 1 '
            'CHECK (enabled IN (0, 1))',
          );
        }
      }
      if (from < 5) {
        await m.createTable(bankTransactions);
        await m.createTable(reconciliationItems);
        await m.createTable(learnedRules);
        await m.createTable(syncState);
        if (to < 15) {
          await customStatement(
            'ALTER TABLE bank_transactions DROP COLUMN is_entry_reference',
          );
        }
      }
      // From 1 the table is created with the column already.
      if (from >= 2 && from < 6 && to >= 6) {
        await m.addColumn(scheduledPayments, scheduledPayments.active);
      }
      if (from >= 4 && from < 7 && to >= 7) {
        await customStatement(
          'ALTER TABLE annual_habits RENAME TO annual_habits_v6',
        );
        await m.createTable(annualHabits);
        await customStatement(
          'INSERT INTO annual_habits (key, state) SELECT key, '
          "CASE WHEN enabled = 0 THEN 'disabled' ELSE 'enabled' END "
          'FROM annual_habits_v6',
        );
        await customStatement('DROP TABLE annual_habits_v6');
      }
      if (from < 8 && to >= 8) {
        await m.addColumn(accounts, accounts.monthlyBudget);
      }
      if (from < 9 && to >= 9) {
        await m.addColumn(accounts, accounts.sortOrder);
        await m.addColumn(categories, categories.sortOrder);
        // Existing rows keep their current (insertion) order.
        await customStatement('UPDATE accounts SET sort_order = rowid');
        await customStatement('UPDATE categories SET sort_order = rowid');
      }
      if (from < 10 && to >= 10) {
        await m.createTable(logEntries);
      }
      if (from < 11 && to >= 11) {
        // The `ignored` status is gone: those lines wait again.
        await customStatement(
          "UPDATE bank_transactions SET status = 'pending' "
          "WHERE status = 'ignored'",
        );
      }
      // Before 5 the table is created in its current shape, columns dropped.
      if (from >= 5 && from < 12 && to >= 12) {
        // Only balance gaps remain: the other items and the "paid in cash"
        // marks go, with the columns they alone used.
        await customStatement(
          "DELETE FROM reconciliation_items WHERE kind <> 'gap'",
        );
        for (final column in [
          'bank_id2',
          'manual_id',
          'suggested_category_id',
        ]) {
          await customStatement(
            'ALTER TABLE reconciliation_items DROP COLUMN $column',
          );
        }
      }
      if (from >= 2 && from < 13 && to >= 13) {
        await m.addColumn(scheduledPayments, scheduledPayments.shiftFrom);
        await m.addColumn(scheduledPayments, scheduledPayments.shiftTo);
      }
      if (from < 14 && to >= 14) {
        await m.addColumn(accounts, accounts.people);
        await m.addColumn(accounts, accounts.myPersonId);
        await m.addColumn(transactions, transactions.personId);
        // From 1 the table is created with the column already.
        if (from >= 2) {
          await m.addColumn(scheduledPayments, scheduledPayments.personId);
        }
        // A joint account gets its two persons, without names, with the
        // identifiers of `jointPeopleOf`.
        await customStatement(
          'UPDATE accounts SET my_person_id = id || \':me\', '
          'people = json_array('
          "json_object('id', id || ':me', 'name', ''), "
          "json_object('id', id || ':other', 'name', '')) "
          "WHERE kind = 'joint'",
        );
      }
      if (from < 15 && to >= 15) {
        await m.createTable(shares);
        await m.createTable(shareTouches);
        // From 4 and below the table is created with the column already.
        if (from >= 5) {
          await m.addColumn(
            bankTransactions,
            bankTransactions.isEntryReference,
          );
        }
      }
    },
    beforeOpen: (details) async {
      // Migration tests stop at versions without the shares.
      if (details.versionNow < 15) return;
      for (final statement in _shareTriggers) {
        await customStatement(statement);
      }
    },
  );
}
