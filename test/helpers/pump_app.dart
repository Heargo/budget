import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The date of the mockup: every widget and E2E test runs on this day.
final testNow = DateTime(2026, 11, 27, 10);

/// An in-memory database loaded with the mockup's demo data.
Future<AppDatabase> demoDatabase() async {
  final db = AppDatabase(NativeDatabase.memory());
  await DemoData.seed(db);
  return db;
}

/// The demo without its only operation before November (Salle de sport on
/// 31 Oct): no month of history, for the tests that need none.
Future<AppDatabase> demoDatabaseWithoutHistory() async {
  final db = await demoDatabase();
  await (db.delete(db.transactions)..where((t) => t.id.equals('tx-19'))).go();
  return db;
}

/// Mounts the whole app for a widget test.
///
/// By default: in-memory database with [DemoData], clock fixed at [testNow],
/// French locale ([now] sets another day). [overrides] come after the defaults and win.
Future<AppDatabase> pumpApp(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Locale locale = const Locale('fr'),
  AppDatabase? database,
  DateTime? now,
}) async {
  final db = database ?? await tester.runAsync(demoDatabase);
  addTearDown(() => db!.close());
  // Tear-downs run last-registered first: unmount the app before closing the
  // database, or a failing test hangs on Drift streams that are still open.
  addTearDown(() => tester.pumpWidget(const SizedBox()));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db!),
        clockProvider.overrideWithValue(FixedClock(now ?? testNow)),
        ...overrides,
      ],
      child: BudgetApp(locale: locale),
    ),
  );
  await tester.pumpAndSettle();
  return db;
}
