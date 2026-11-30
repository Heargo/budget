import 'package:budget/application/categories.dart';
import 'package:budget/application/import.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/import/spreadsheet_parser.dart';
import 'package:budget/domain/model/account.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

ImportedEntry _entry(String id, String account) => ImportedEntry(
  id: id,
  sheet: 'Dépenses',
  date: DateTime(2026, 11, 20),
  account: account,
  category: 'Divers',
  amount: -1000,
  comment: 'Test',
);

void main() {
  late AppDatabase db;

  setUp(() async => db = await demoDatabase());
  tearDown(() => db.close());

  // "Livret A" and "Compte courant" already exist in the demo and would be
  // matched, so the new accounts use unknown names.
  test('applyImport creates a new "Livret jeune" as savings and a new '
      '"Principal" as current', () async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(testNow)),
      ],
    );
    addTearDown(container.dispose);
    final file = SpreadsheetImport(
      expenses: [
        _entry('imp-0000000000000001', 'Livret jeune'),
        _entry('imp-0000000000000002', 'Principal'),
      ],
      incomes: const [],
      transfers: const [],
      accounts: const {'Livret jeune': 1, 'Principal': 1},
      categories: const {'Divers': 2},
      from: DateTime(2026, 11, 20),
      to: DateTime(2026, 11, 20),
      errors: const [],
    );
    final ref = container.read(useCaseRefProvider);
    final preview = await previewImport(ref, file);
    await applyImport(ref, preview, const ImportChoices());

    final accounts = await container
        .read(accountRepositoryProvider)
        .watchAll()
        .first;
    expect(
      accounts.singleWhere((a) => a.name == 'Livret jeune').kind,
      AccountKind.savings,
    );
    expect(
      accounts.singleWhere((a) => a.name == 'Principal').kind,
      AccountKind.current,
    );
  });
}
