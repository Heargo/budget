import 'package:budget/application/providers.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/file_gateway.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/backup_fixtures.dart';
import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/joint_fixtures.dart';
import '../../../helpers/joint_screen.dart';
import '../../../helpers/pump_app.dart';

const _lock = Key('add.sharedLock');

Future<void> _restoreSheet(WidgetTester tester, JointApp joint) async {
  await pumpApp(
    tester,
    database: joint.db,
    overrides: [
      secretStoreProvider.overrideWithValue(joint.secrets),
      phoneLinkProvider.overrideWithValue(joint.link),
      fileGatewayProvider.overrideWithValue(
        FakeFileGateway(
          pickResult: PickedFile(
            name: 'budget-2026-11-27.json',
            bytes: backupBytes(backupV1Json()),
          ),
        ),
      ),
    ],
  );
  await settle(tester);
  await tapOn(tester, find.byTooltip('Réglages'));
  await tapOn(tester, find.byKey(const Key('settings.data.restore')));
}

Future<void> _openOp(WidgetTester tester, String label) =>
    tapOn(tester, find.text(label).first);

TextField _amount(WidgetTester tester) =>
    tester.widget<TextField>(find.byKey(const Key('add.amount')));

final _delete = find.widgetWithText(TextButton, 'Supprimer');

void main() {
  testWidgets('restoring a shared account announces the end of the share', (
    tester,
  ) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.share();

    await _restoreSheet(tester, joint);

    expect(saidIn('backup.restore.sharing', 'partage'), findsOneWidget);
  });

  testWidgets('without a share the restore sheet says nothing about it, and '
      'with one it does', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await _restoreSheet(tester, joint);

    expect(said('Restaurer une sauvegarde'), findsWidgets);
    expect(find.byKey(const Key('backup.restore.sharing')), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    // The same screen, once shared.
    await drive(tester, _pair(tester, joint));
    await tapOn(tester, find.byKey(const Key('settings.data.restore')));

    expect(find.byKey(const Key('backup.restore.sharing')), findsOneWidget);
  });

  for (final mode in ['account.joint', 'account.savings']) {
    testWidgets('a shared account stays joint ($mode)', (tester) async {
      tallView(tester);
      final joint = await JointApp.create(tester);
      await joint.share();
      await joint.boot();
      await tapOn(tester, find.byTooltip('Comptes'));
      await tapOn(tester, find.byKey(const Key('account.edit.acc-joint')));

      await tapOn(tester, find.byKey(Key(mode)));

      expect(said("Arrêtez d'abord le partage"), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(
              find.descendant(
                of: find.byKey(const Key('account.joint')),
                matching: find.byType(SwitchListTile),
              ),
            )
            .value,
        isTrue,
      );
    });
  }

  testWidgets('a transfer from an account that is not here: amount, date and '
      'deletion are locked, with the reason', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.share(
      before: (_) => insertOp(
        joint.db,
        'in',
        20000,
        'Virement reçu',
        transferId: 'tr-far',
      ),
    );
    await joint.boot();

    await _openOp(tester, 'Virement reçu');

    expect(find.byKey(_lock), findsOneWidget);
    expect(_amount(tester).readOnly, isTrue);
    await tapOn(tester, find.byKey(const Key('add.date')));
    expect(find.byType(DatePickerDialog), findsNothing);
    if (_delete.evaluate().isNotEmpty) await tapOn(tester, _delete);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a locked transfer still takes another person, category and '
      'label', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    final db = joint.db;
    await joint.share(
      before: (_) =>
          insertOp(db, 'in', 20000, 'Virement reçu', transferId: 'tr-far'),
    );
    await joint.boot();
    await _openOp(tester, 'Virement reçu');
    expect(find.byKey(_lock), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('add.who.other')));
    await tapOn(tester, find.text('Salaire'));
    await tester.enterText(find.byKey(const Key('add.label')), 'Part de Léa');
    await settle(tester);
    await tapOn(tester, find.byKey(const Key('add.save')));

    final saved = (await drive(
      tester,
      DriftTransactionRepository(db).getById('in'),
    ))!;
    expect(saved.personId, lea.id);
    expect(saved.categoryId, 'cat-salary');
    expect(saved.label, 'Part de Léa');
    expect(saved.amount.cents, 20000);
    expect(saved.date, DateTime(2026, 11, 27));
    expect(saved.transferId, 'tr-far');
  });

  testWidgets('the lock is only for the movement without the other account: a '
      'transfer with both accounts here is free', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    final db = joint.db;
    await joint.share(
      before: (_) async {
        await insertOp(db, 'far', 20000, 'Virement reçu', transferId: 'tr-far');
        await insertOp(
          db,
          'out',
          -5000,
          'Vers le joint',
          account: DemoData.currentAccountId,
          transferId: 'tr-here',
        );
        await insertOp(db, 'in', 5000, 'Vers le joint', transferId: 'tr-here');
      },
    );
    await joint.boot();

    await _openOp(tester, 'Vers le joint');
    expect(find.byKey(_lock), findsNothing);
    expect(_amount(tester).readOnly, isFalse);
    expect(_delete, findsOneWidget);
    await tapOn(tester, find.byKey(const Key('add.date')));
    expect(find.byType(DatePickerDialog), findsOneWidget);
    await tapOn(tester, find.text('Annuler'));
    await tapOn(tester, find.byTooltip('Fermer'));

    await _openOp(tester, 'Virement reçu');
    expect(find.byKey(_lock), findsOneWidget);
  });

  testWidgets('without a share, a movement left alone is locked by nothing', (
    tester,
  ) async {
    tallView(tester);
    final db = (await tester.runAsync(demoDatabase))!;
    await tester.runAsync(
      () => insertOp(db, 'in', 20000, 'Virement reçu', transferId: 'tr-far'),
    );
    await pumpApp(tester, database: db);
    await settle(tester);

    await _openOp(tester, 'Virement reçu');
    expect(find.byKey(_lock), findsNothing);
    expect(_amount(tester).readOnly, isFalse);
    await tapOn(tester, _delete);
    await tapOn(tester, _delete.last);

    expect(
      await drive(tester, DriftTransactionRepository(db).getById('in')),
      isNull,
    );
  });
}

/// Associates the running app with the other phone.
Future<void> _pair(WidgetTester tester, JointApp joint) async {
  final mine = joint.app.read(sharingProvider);
  await mine.offer(DemoData.jointAccountId);
  final incoming = mine.pairingRequests.first;
  final theirs = await joint.other.sharing.join(joint.net.a.invitation!);
  final request = await incoming;
  await Future.wait([
    mine.confirm(request),
    joint.other.sharing.confirm(theirs),
  ]);
  await joint.other.sharing.unite();
}
