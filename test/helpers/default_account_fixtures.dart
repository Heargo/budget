import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_settings_repository.dart';
import 'package:budget/domain/settings_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pump_app.dart';

/// The demo database with Compte joint as default account and, optionally,
/// the home opened on it. Built outside the fake-async zone.
Future<AppDatabase> demoDatabaseWithJointDefault(
  WidgetTester tester, {
  bool homeOnDefault = false,
}) async {
  final db = (await tester.runAsync(demoDatabase))!;
  await tester.runAsync(() async {
    final settings = DriftSettingsRepository(db);
    await settings.setDefaultAccountId(DemoData.jointAccountId);
    if (homeOnDefault) {
      await settings.setHomeAccountFilter(HomeAccountFilter.defaultAccount);
    }
  });
  return db;
}
