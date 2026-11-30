import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/fake_backup_destination.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Réglages → Sauvegarde automatique → Chaque jour avec un '
      'dossier, puis relance : le fichier du jour est écrit', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = await demoDatabase();
    addTearDown(db.close);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    final fake = FakeBackupDestination();

    Future<void> launch() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(FixedClock(testNow)),
            backupDestinationProvider.overrideWithValue(fake),
          ],
          child: const BudgetApp(locale: Locale('fr')),
        ),
      );
      await tester.pumpAndSettle();
    }

    await launch();
    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('settings.autoBackup')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.autoBackup')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('autoBackup.sheet')),
        matching: find.text('Chaque jour'),
      ),
    );
    await tester.pumpAndSettle();
    expect(fake.pickCount, 1);
    expect(find.textContaining('Chaque jour · Documents/Budget'), findsWidgets);

    // Close the sheet, then restart the app on the same database.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    fake.files.clear();
    fake.writes.clear();
    await tester.pumpWidget(const SizedBox());
    await launch();

    expect(fake.writes, ['budget-auto-2026-11-27.json']);
    expect(fake.files.keys, ['budget-auto-2026-11-27.json']);
  });
}
