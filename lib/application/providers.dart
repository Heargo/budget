import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/database.dart';
import '../data/repositories/drift_account_repository.dart';
import '../data/repositories/drift_annual_habit_repository.dart';
import '../data/repositories/drift_category_repository.dart';
import '../data/repositories/drift_scheduled_payment_repository.dart';
import '../data/repositories/drift_settings_repository.dart';
import '../data/repositories/drift_transaction_repository.dart';
import '../domain/account_repository.dart';
import '../domain/annual_habit_repository.dart';
import '../domain/category_repository.dart';
import '../domain/clock.dart';
import '../domain/scheduled_payment_repository.dart';
import '../domain/settings_repository.dart';
import '../domain/transaction_repository.dart';

/// Overridden in `main` (on-disk database) and in tests (in-memory).
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final clockProvider = Provider<Clock>((ref) => const SystemClock());

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => DriftAccountRepository(ref.watch(databaseProvider)),
);

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => DriftCategoryRepository(ref.watch(databaseProvider)),
);

final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => DriftTransactionRepository(ref.watch(databaseProvider)),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => DriftSettingsRepository(ref.watch(databaseProvider)),
);

final scheduledPaymentRepositoryProvider = Provider<ScheduledPaymentRepository>(
  (ref) => DriftScheduledPaymentRepository(ref.watch(databaseProvider)),
);

final annualHabitRepositoryProvider = Provider<AnnualHabitRepository>(
  (ref) => DriftAnnualHabitRepository(ref.watch(databaseProvider)),
);
