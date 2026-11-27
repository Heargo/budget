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

@DriftDatabase(tables: [Accounts, Categories, Transactions, Settings])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (m) => m.createAll());
}
