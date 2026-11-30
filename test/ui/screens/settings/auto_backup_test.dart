import 'package:budget/application/auto_backup.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/domain/backup/auto_backup.dart';
import 'package:budget/domain/budget_error.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/auto_backup_setup.dart';
import '../../../helpers/fake_backup_destination.dart';
import '../../../helpers/pump_app.dart';

const _todayFile = 'budget-auto-2026-11-27.json';
const _row = Key('settings.autoBackup');
const _sheet = Key('autoBackup.sheet');

/// Mounts the app on the demo data, with the auto-backup settings stored first.
Future<void> _pump(
  WidgetTester tester,
  FakeBackupDestination fake, {
  AutoBackupFrequency? frequency,
  DateTime? lastSuccess,
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = (await tester.runAsync(demoDatabase))!;
  if (frequency != null) {
    await tester.runAsync(
      () => configureAutoBackup(
        db,
        frequency: frequency,
        lastSuccess: lastSuccess,
      ),
    );
  }
  await pumpApp(
    tester,
    database: db,
    locale: locale,
    overrides: [backupDestinationProvider.overrideWithValue(fake)],
  );
}

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

Future<void> _openSheet(WidgetTester tester) async {
  await _openSettings(tester);
  await tester.ensureVisible(find.byKey(_row));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(_row));
  await tester.pumpAndSettle();
}

Finder _inRow(String text) =>
    find.descendant(of: find.byKey(_row), matching: find.textContaining(text));

Finder _inSheet(String text) => find.descendant(
  of: find.byKey(_sheet),
  matching: find.textContaining(text),
);

void main() {
  testWidgets('the Données section starts with the Sauvegarde automatique '
      'row, off by default', (tester) async {
    await _pump(tester, FakeBackupDestination());
    await _openSettings(tester);
    await tester.ensureVisible(find.byKey(_row));

    expect(_inRow('Sauvegarde automatique'), findsOneWidget);
    expect(_inRow('Désactivée'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(_row)).dy,
      lessThan(
        tester.getTopLeft(find.byKey(const Key('settings.data.export'))).dy,
      ),
    );
    expect(
      tester.getTopLeft(find.byKey(_row)).dy,
      greaterThan(tester.getTopLeft(find.text('Données')).dy),
    );
  });

  testWidgets('the sheet offers the three frequencies, the folder, the '
      'button and the notice', (tester) async {
    await _pump(tester, FakeBackupDestination());
    await _openSheet(tester);

    expect(_inSheet('Désactivée'), findsOneWidget);
    expect(_inSheet('Chaque jour'), findsOneWidget);
    expect(_inSheet('Chaque semaine'), findsOneWidget);
    expect(_inSheet('Choisir un dossier'), findsOneWidget);
    expect(_inSheet('Sauvegarder maintenant'), findsOneWidget);
    expect(
      _inSheet(
        'Contient vos opérations, sans les secrets bancaires. '
        'Les 10 dernières sont gardées.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('Chaque semaine without a folder opens the folder choice; '
      'the chosen folder turns it on', (tester) async {
    final fake = FakeBackupDestination();
    await _pump(tester, fake);
    await _openSheet(tester);

    await tester.tap(
      find.descendant(
        of: find.byKey(_sheet),
        matching: find.text('Chaque semaine'),
      ),
    );
    await tester.pumpAndSettle();

    expect(fake.pickCount, 1);
    expect(_inRow('Chaque semaine · Documents/Budget'), findsOneWidget);
    expect(_inSheet('Documents/Budget'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byKey(_sheet)),
    );
    final settings = await container.read(autoBackupSettingsProvider.future);
    expect(settings.frequency, AutoBackupFrequency.weekly);
    expect(settings.folder?.uri, testBackupFolder.uri);
  });

  testWidgets('cancelling the folder choice leaves Désactivée', (tester) async {
    final fake = FakeBackupDestination(pickResult: null);
    await _pump(tester, fake);
    await _openSheet(tester);

    await tester.tap(
      find.descendant(
        of: find.byKey(_sheet),
        matching: find.text('Chaque semaine'),
      ),
    );
    await tester.pumpAndSettle();

    expect(fake.pickCount, 1);
    expect(_inRow('Désactivée'), findsOneWidget);
    expect(_inRow('Chaque semaine'), findsNothing);
    expect(fake.writes, isEmpty);
  });

  testWidgets('with a folder and a success this morning the subtitle says '
      'everything', (tester) async {
    await _pump(
      tester,
      FakeBackupDestination(),
      frequency: AutoBackupFrequency.daily,
      lastSuccess: DateTime(2026, 11, 27, 8, 12),
    );
    await _openSettings(tester);
    await tester.ensureVisible(find.byKey(_row));

    expect(
      _inRow("Chaque jour · Documents/Budget · dernière aujourd'hui 08:12"),
      findsOneWidget,
    );
  });

  testWidgets('"Sauvegarder maintenant" writes the file of the day and '
      'confirms with a toast', (tester) async {
    final fake = FakeBackupDestination();
    await _pump(
      tester,
      fake,
      frequency: AutoBackupFrequency.daily,
      lastSuccess: DateTime(2026, 11, 27, 8, 12),
    );
    expect(fake.writes, isEmpty);
    await _openSheet(tester);

    await tester.ensureVisible(find.text('Sauvegarder maintenant'));
    await tester.tap(find.text('Sauvegarder maintenant'));
    await tester.pumpAndSettle();

    expect(fake.writes, [_todayFile]);
    expect(find.text('Sauvegarde effectuée'), findsOneWidget);
    expect(_inRow("dernière aujourd'hui 10:00"), findsOneWidget);
  });

  testWidgets('due at launch: the file is written without any toast', (
    tester,
  ) async {
    final fake = FakeBackupDestination();
    await _pump(tester, fake, frequency: AutoBackupFrequency.daily);

    expect(fake.writes, [_todayFile]);
    expect(find.byKey(const Key('toast')), findsNothing);
  });

  testWidgets('a failing write at launch shows the warning toast and the '
      'sheet gives the reason', (tester) async {
    final fake = FakeBackupDestination(
      writeError: const BackupFolderNotFound(),
    );
    await _pump(tester, fake, frequency: AutoBackupFrequency.daily);

    expect(
      find.text(
        'Sauvegarde automatique impossible : '
        'Dossier introuvable : choisissez-le de nouveau',
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Réglages'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(_row));
    await tester.tap(find.byKey(_row));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('autoBackup.last')),
        matching: find.textContaining('Dossier introuvable'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('back in the foreground, a backup that failed is tried '
      'again', (tester) async {
    final fake = FakeBackupDestination(
      writeError: const BackupFolderNotFound(),
    );
    await _pump(tester, fake, frequency: AutoBackupFrequency.daily);
    expect(fake.files, isEmpty);

    fake.writeError = null;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(fake.writes, [_todayFile]);
  });

  testWidgets('the first screen is displayed without waiting for a blocked '
      'backup', (tester) async {
    final fake = FakeBackupDestination()..block();
    await _pump(tester, fake, frequency: AutoBackupFrequency.daily);

    expect(find.byTooltip('Réglages'), findsOneWidget);
    expect(find.text('Dépenses du mois'), findsWidgets);
    expect(fake.writes, isEmpty);

    fake.release();
    await tester.pumpAndSettle();
    expect(fake.writes, [_todayFile]);
  });

  testWidgets('the sheet is translated', (tester) async {
    await _pump(tester, FakeBackupDestination(), locale: const Locale('en'));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(_row));

    expect(_inRow('Automatic backup'), findsOneWidget);
    expect(_inRow('Off'), findsOneWidget);

    await tester.tap(find.byKey(_row));
    await tester.pumpAndSettle();
    expect(_inSheet('Every day'), findsOneWidget);
    expect(_inSheet('Every week'), findsOneWidget);
    expect(_inSheet('Back up now'), findsOneWidget);
  });
}
