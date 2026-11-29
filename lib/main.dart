import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'application/providers.dart';
import 'data/banking/fake_bank_source.dart';
import 'data/db/database.dart';
import 'data/demo/demo_data.dart';
import 'ui/app.dart';

const _demo = bool.fromEnvironment('DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase(driftDatabase(name: 'budget'));
  if (_demo && await DemoData.isEmpty(db)) await DemoData.seed(db);
  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        if (_demo) bankSourceProvider.overrideWithValue(FakeBankSource()),
      ],
      child: const BudgetApp(),
    ),
  );
}
