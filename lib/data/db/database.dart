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

  /// Recurrence anchor when [startDate] holds the first due date instead.
  DateTimeColumn get anchorDate => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Yearly habits the user switched off or on (absent row: enabled).
@DataClassName('AnnualHabitRow')
class AnnualHabits extends Table {
  TextColumn get key => text()();
  BoolColumn get enabled => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    Settings,
    ScheduledPayments,
    AnnualHabits,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Streams stop as soon as their last listener detaches: no pending timer
  /// outlives a screen, so `close()` never waits on one (widget tests).
  AppDatabase(QueryExecutor e)
    : super(DatabaseConnection(e, closeStreamsSynchronously: true));

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) await m.createTable(scheduledPayments);
      if (from == 2) {
        await m.addColumn(
          scheduledPayments,
          scheduledPayments.materializedThrough,
        );
        await m.addColumn(scheduledPayments, scheduledPayments.anchorDate);
      }
      if (from < 4) await m.createTable(annualHabits);
    },
  );
}
