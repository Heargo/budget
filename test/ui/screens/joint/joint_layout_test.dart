import 'package:budget/domain/model/account.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/joint_screen.dart';

/// A small phone with large text: any overflow fails the test.
void _small(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = 1.5;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
}

/// Opens the screen from a tall view (the entries are tested elsewhere), then
/// shrinks it.
Future<void> _open(WidgetTester tester, JointApp joint) async {
  tallView(tester);
  await joint.boot();
  await joint.openJoint();
  _small(tester);
  await settle(tester);
}

void main() {
  testWidgets('at 320 dp and 1.5 text: the screen, the QR code and the code', (
    tester,
  ) async {
    final joint = await JointApp.create(tester);
    await _open(tester, joint);

    await tapOn(tester, said('Afficher mon QR code'));
    expect(find.byKey(const Key('joint.qr')), findsOneWidget);
    await drive(tester, joint.other.sharing.join(joint.net.a.invitation!));
    await settle(tester);

    await tester.ensureVisible(said("C'est le même"));
    await settle(tester);
    expect(said("C'est le même").hitTestable(), findsOneWidget);
    expect(said('Codes différents'), findsOneWidget);
  });

  testWidgets('at 320 dp and 1.5 text: where to put the account', (
    tester,
  ) async {
    final joint = await JointApp.create(tester, scans: true);
    await tester.runAsync(
      () => joint.other.addAccount(
        id: 'a-joint',
        name: 'Maison commune',
        kind: AccountKind.joint,
      ),
    );
    await _open(tester, joint);
    await drive(tester, joint.other.sharing.offer('a-joint'));
    final incoming = joint.other.sharing.pairingRequests.first;
    joint.scanner.result = joint.net.a.invitation;
    await tapOn(tester, said("Scanner le QR code de l'autre"));
    final theirs = await drive(tester, incoming);
    final confirmed = joint.other.sharing.confirm(theirs);
    await tapOn(tester, said("C'est le même"));
    await drive(tester, confirmed);
    await settle(tester);

    await tester.ensureVisible(said('Partager ce compte'));
    await settle(tester);
    expect(said('Partager ce compte').hitTestable(), findsOneWidget);
  });

  testWidgets('at 320 dp and 1.5 text: a disagreement and its two versions', (
    tester,
  ) async {
    final joint = await JointApp.create(tester);
    await amountDisagreement(joint);
    await _open(tester, joint);

    await tapOn(tester, find.byKey(const Key('joint.conflict.op-drive')));
    await tapOn(tester, find.byKey(const Key('joint.choice.mine')));
    await tester.ensureVisible(said('Garder cette version'));
    await settle(tester);
    expect(said('Garder cette version').hitTestable(), findsOneWidget);
  });

  testWidgets('at 320 dp and 1.5 text: offline, in English', (tester) async {
    final joint = await JointApp.create(tester);
    await joint.share();
    tallView(tester);
    await joint.boot(locale: const Locale('en'));
    await joint.openJoint(tab: 'Sync');
    joint.net.disconnect();
    await joint.spend(-1200, 'Bread');
    _small(tester);
    await settle(tester);

    await tapOn(tester, said('Sync now'));

    expect(said("Léa's phone not found"), findsWidgets);
    await tester.ensureVisible(said('Stop sharing'));
    await settle(tester);
    expect(said('Stop sharing').hitTestable(), findsOneWidget);
  });
}
