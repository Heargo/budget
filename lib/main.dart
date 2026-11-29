import 'dart:async';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'application/app_log.dart';
import 'application/providers.dart';
import 'data/banking/fake_bank_source.dart';
import 'data/db/database.dart';
import 'data/demo/demo_data.dart';
import 'domain/log_entry.dart';
import 'ui/app.dart';

const _demo = bool.fromEnvironment('DEMO');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = AppDatabase(driftDatabase(name: 'budget'));
  if (_demo && await DemoData.isEmpty(db)) await DemoData.seed(db);
  final container = ProviderContainer(
    overrides: [
      databaseProvider.overrideWithValue(db),
      if (_demo) bankSourceProvider.overrideWithValue(FakeBankSource()),
    ],
  );
  final log = container.read(appLogProvider);
  unawaited(log.logAppStart());

  // Uncaught errors reach the journal (type name only, never the message),
  // then the default handling: console report in debug.
  final previousOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    unawaited(
      log.error(
        LogCategory.app,
        'Flutter error: ${describeError(details.exception)}',
      ),
    );
    // Console report in debug only; release keeps logcat free of details.
    if (kDebugMode) {
      if (previousOnError != null) {
        previousOnError(details);
      } else {
        FlutterError.presentError(details);
      }
    }
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    unawaited(
      log.error(LogCategory.app, 'Uncaught error: ${describeError(error)}'),
    );
    // Handled in release; in debug, let the console report it.
    return !kDebugMode;
  };

  runApp(
    UncontrolledProviderScope(container: container, child: const BudgetApp()),
  );
}
