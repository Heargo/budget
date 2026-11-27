import 'package:budget/application/providers.dart';
import 'package:budget/domain/file_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/backup_fixtures.dart';
import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/pump_app.dart';

Future<FakeFileGateway> _openSheet(WidgetTester tester, String json) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final gateway = FakeFileGateway(
    pickResult: PickedFile(
      name: 'budget-2026-11-27.json',
      bytes: backupBytes(json),
    ),
  );
  await pumpApp(
    tester,
    overrides: [fileGatewayProvider.overrideWithValue(gateway)],
  );
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.byKey(const Key('settings.data.restore')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('settings.data.restore')));
  await tester.pumpAndSettle();
  return gateway;
}

Finder _count(String name, String value) => find.descendant(
  of: find.byKey(Key('backup.count.$name')),
  matching: find.text(value),
);

void main() {
  testWidgets('the sheet summarises the file: export date and counts', (
    tester,
  ) async {
    await _openSheet(tester, backupV1Json());

    expect(find.text('Restaurer une sauvegarde'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(const Key('backup.restore.exportedAt')),
        matching: find.textContaining('2026'),
      ),
      findsOneWidget,
    );
    expect(_count('accounts', '3'), findsOneWidget);
    expect(_count('categories', '11'), findsOneWidget);
    expect(_count('transactions', '14'), findsOneWidget);
    expect(_count('scheduledPayments', '12'), findsOneWidget);
    expect(_count('rules', '0'), findsOneWidget);
  });

  testWidgets('the warning gives the number of current operations', (
    tester,
  ) async {
    await _openSheet(tester, twoOperationBackupJson());

    expect(
      find.text('Remplace les données actuelles (14 opérations)'),
      findsOneWidget,
    );
    expect(_count('transactions', '2'), findsOneWidget);
    expect(find.text('Restaurer'), findsOneWidget);
    expect(find.text('Annuler'), findsOneWidget);
  });

  testWidgets('Annuler closes the sheet and leaves the data alone', (
    tester,
  ) async {
    await _openSheet(tester, twoOperationBackupJson());

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();

    expect(find.text('Annuler'), findsNothing);
    expect(find.text('Sauvegarde restaurée'), findsNothing);
    await tester.tap(find.byKey(const Key('settings.back')));
    await tester.pumpAndSettle();
    expect(find.text('Boulangerie'), findsOneWidget);
  });

  testWidgets('a file from a newer app shows an error and restores '
      'nothing', (tester) async {
    await _openSheet(tester, editedBackupJson((json) => json['version'] = 2));

    expect(
      find.descendant(
        of: find.byKey(const Key('backup.restore.error')),
        matching: find.text("Sauvegarde d'une version plus récente de l'app"),
      ),
      findsOneWidget,
    );
    expect(find.text('Sauvegarde restaurée'), findsNothing);
    expect(
      find.text('Remplace les données actuelles (14 opérations)'),
      findsNothing,
    );
  });

  testWidgets('a file that is not a backup shows an error', (tester) async {
    await _openSheet(tester, 'not a backup');

    expect(find.byKey(const Key('backup.restore.error')), findsOneWidget);
    expect(find.text('Restaurer'), findsNothing);
  });

  testWidgets('Restaurer replaces the data, shows the message and returns '
      'to the home', (tester) async {
    await _openSheet(tester, twoOperationBackupJson());

    await tester.tap(find.text('Restaurer'));
    await tester.pumpAndSettle();

    expect(find.text('Sauvegarde restaurée'), findsOneWidget);
    // Back on the home: only the two restored operations are listed.
    expect(find.byKey(const Key('settings.back')), findsNothing);
    expect(find.text('Auchan'), findsOneWidget);
    expect(find.text('Navigo'), findsOneWidget);
    expect(find.text('Boulangerie'), findsNothing);
    expect(find.text('Pharmacie'), findsNothing);
  });
}
