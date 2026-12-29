import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/model/account.dart';
import 'package:budget/domain/model/person.dart';
import 'package:budget/domain/sharing/phone_link.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/joint_screen.dart';

const _showQr = 'Afficher mon QR code';
const _scan = "Scanner le QR code de l'autre";
const _same = "C'est le même";
const _codeTitle = 'Le même code sur les deux ?';
const _merge = 'Où mettre le compte joint ?';

/// The app shows its QR code and the other phone scans it.
Future<(JointApp, PairingAttempt)> _scanned(
  WidgetTester tester, {
  bool codesDiffer = false,
}) async {
  tallView(tester);
  final joint = await JointApp.create(tester);
  joint.net.codesDiffer = codesDiffer;
  await joint.boot();
  await joint.openJoint();
  await tapOn(tester, said(_showQr));
  final theirs = await drive(
    tester,
    joint.other.sharing.join(joint.net.a.invitation!),
  );
  await settle(tester);
  return (joint, theirs);
}

/// The app is the scanning phone: its joint account holds two operations in
/// common with the other phone and one of its own, which has two of its own.
Future<JointApp> _scanner(WidgetTester tester) async {
  tallView(tester);
  final joint = await JointApp.create(tester, scans: true);
  await tester.runAsync(() async {
    final db = joint.db;
    await db.delete(db.scheduledPayments).go();
    await (db.delete(
      db.transactions,
    )..where((t) => t.accountId.equals(DemoData.jointAccountId))).go();
    await insertOp(db, 'app-1', -1000, 'Pain', day: 10);
    await insertOp(db, 'app-2', -2000, 'Essence', day: 11);
    await insertOp(db, 'app-3', -3000, 'Fleurs', day: 12);
    final other = joint.other;
    await other.addAccount(
      id: 'a-joint',
      name: 'Maison commune',
      kind: AccountKind.joint,
      opening: 100000,
      people: const [
        Person(id: hugoId, name: 'Hugo'),
        Person(id: leaId, name: 'Léa'),
      ],
      me: hugoId,
    );
    await other.add('h-1', -1000, account: 'a-joint', day: 10);
    await other.add('h-2', -2000, account: 'a-joint', day: 11);
    await other.add('h-3', -4000, account: 'a-joint', day: 13);
    await other.add('h-4', -5000, account: 'a-joint', day: 14);
  });
  await joint.boot();
  await joint.openJoint();
  return joint;
}

/// Scans the other phone's QR code and confirms the code on both sides.
Future<void> _scanAndConfirm(WidgetTester tester, JointApp joint) async {
  await drive(tester, joint.other.sharing.offer('a-joint'));
  final incoming = joint.other.sharing.pairingRequests.first;
  joint.scanner.result = joint.net.a.invitation;
  await tapOn(tester, said(_scan));
  final theirs = await drive(tester, incoming);
  final confirmed = joint.other.sharing.confirm(theirs);
  await tapOn(tester, said(_same));
  expect(await drive(tester, confirmed), isTrue);
  await settle(tester);
}

void main() {
  testWidgets('not shared: the screen explains the share and offers to show '
      'or to scan a QR code', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.boot();
    await joint.openJoint();

    expect(said('Le même compte joint sur deux téléphones'), findsOneWidget);
    expect(said(_showQr), findsOneWidget);
    expect(said(_scan), findsOneWidget);
    expect(said('Ce qui est partagé'), findsOneWidget);
    expect(said('Ce qui ne part jamais'), findsOneWidget);
    expect(said('Arrêter le partage'), findsNothing);
    expect(said('Synchroniser maintenant'), findsNothing);
  });

  testWidgets('the app shows its QR code, then both compare the code and the '
      'screen shows the phone of the other person', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.boot();
    await joint.openJoint();
    await tapOn(tester, said(_showQr));

    expect(said('Mon QR code'), findsWidgets);
    expect(find.byKey(const Key('joint.qr')), findsOneWidget);
    expect(said("En attente de l'autre téléphone"), findsOneWidget);
    expect(joint.net.a.running, isTrue);

    final theirs = await drive(
      tester,
      joint.other.sharing.join(joint.net.a.invitation!),
    );
    await settle(tester);
    expect(said(_codeTitle), findsOneWidget);
    expect(said('482 913'), findsOneWidget);

    final confirmed = joint.other.sharing.confirm(theirs);
    await tapOn(tester, said(_same));
    expect(await drive(tester, confirmed), isTrue);
    await drive(tester, joint.other.sharing.unite());
    await settle(tester);

    expect(said(_codeTitle), findsNothing);
    expect(said('Téléphone de Léa'), findsOneWidget);
    expect(find.text('À jour'), findsOneWidget);
    expect(said(_showQr), findsNothing);
  });

  testWidgets('closing the QR code sheet stops listening', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.boot();
    await joint.openJoint();
    await tapOn(tester, said(_showQr));

    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    expect(find.byKey(const Key('joint.qr')), findsNothing);
    expect(joint.net.a.running, isFalse);
    expect(said(_showQr), findsOneWidget);
  });

  testWidgets('codes that differ: nothing is shared', (tester) async {
    final (joint, theirs) = await _scanned(tester, codesDiffer: true);
    // The app shows 105377, the other phone something else.
    expect(theirs.code, isNot('105377'));
    expect(said('105'), findsOneWidget);

    await tapOn(tester, said('Codes différents'));

    expect(said('Association annulée'), findsOneWidget);
    expect(await drive(tester, joint.other.sharing.confirm(theirs)), isFalse);
    expect(joint.net.a.paired, isNull);
    expect(joint.net.requests, isEmpty);
    expect((await joint.state()).accountId, isNull);
    expect(said(_showQr), findsOneWidget);
  });

  testWidgets('the app scans: the account is united with the local one, after '
      'a summary', (tester) async {
    final joint = await _scanner(tester);
    await _scanAndConfirm(tester, joint);

    expect(said(_merge), findsOneWidget);
    expect(said('Hugo partage « Maison commune »'), findsOneWidget);
    expect(said('Réunir avec mon Compte joint'), findsOneWidget);
    expect(said('Créer un nouveau compte'), findsOneWidget);
    expect(saidIn('joint.sum.merged', '2'), findsOneWidget);
    expect(saidIn('joint.sum.received', '2'), findsOneWidget);
    expect(saidIn('joint.sum.sent', '1'), findsOneWidget);
    expect(said('Reçues de Hugo'), findsOneWidget);
    expect(said('Envoyées à Hugo'), findsOneWidget);
    // Nothing is written before the confirmation.
    expect(await joint.op('h-3'), isNull);

    await tapOn(tester, said('Partager ce compte'));

    expect(said('Compte joint partagé avec Hugo'), findsOneWidget);
    expect(said(_merge), findsNothing);
    expect(said('Téléphone de Hugo'), findsWidgets);
    expect((await joint.state()).accountId, DemoData.jointAccountId);
    expect((await joint.op('h-3'))!.accountId, DemoData.jointAccountId);
  });

  testWidgets('the app scans: a new account can be created instead', (
    tester,
  ) async {
    final joint = await _scanner(tester);
    await _scanAndConfirm(tester, joint);

    await tapOn(tester, find.byKey(const Key('joint.into.new')));

    expect(find.byKey(const Key('joint.sum.merged')), findsNothing);
    expect(find.byKey(const Key('joint.sum.sent')), findsNothing);
    expect(saidIn('joint.sum.received', '4'), findsOneWidget);

    await tapOn(tester, said('Partager ce compte'));

    final shared = (await joint.state()).accountId;
    expect(shared, isNotNull);
    expect(shared, isNot(DemoData.jointAccountId));
    expect((await joint.op('h-3'))!.accountId, shared);
    expect((await joint.op('app-3'))!.accountId, DemoData.jointAccountId);
  });

  testWidgets('the network fails during the union: the sheet says so and the '
      'union can be tried again', (tester) async {
    final joint = await _scanner(tester);
    await _scanAndConfirm(tester, joint);
    joint.net.cut(Cut.request);

    await tapOn(tester, said('Partager ce compte'));

    expect(said('Téléphone de Hugo introuvable'), findsOneWidget);
    expect(said(_merge), findsOneWidget);
    expect(await joint.op('h-3'), isNull);

    joint.net.heal();
    await tapOn(tester, said('Partager ce compte'));

    expect(said(_merge), findsNothing);
    expect(await joint.op('h-3'), isNotNull);
  });

  testWidgets('a cancelled scan leaves the screen as it was', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester, scans: true);
    await joint.boot();
    await joint.openJoint();

    await tapOn(tester, said(_scan));

    expect(joint.scanner.scans, 1);
    expect(said(_codeTitle), findsNothing);
    expect(said('Association impossible'), findsNothing);
    expect(said(_scan), findsOneWidget);
    expect(joint.net.b.running, isFalse);
  });

  testWidgets('a QR code reader that cannot open is reported', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester, scans: true);
    joint.scanner.unavailable = true;
    await joint.boot();
    await joint.openJoint();

    await tapOn(tester, said(_scan));

    expect(said('Lecteur de QR code indisponible'), findsOneWidget);
    expect(said(_scan), findsOneWidget);
  });

  testWidgets('a QR code of something else is refused', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester, scans: true);
    joint.scanner.result = 'https://example.com';
    await joint.boot();
    await joint.openJoint();

    await tapOn(tester, said(_scan));

    expect(said('Association impossible'), findsOneWidget);
    expect(said(_codeTitle), findsNothing);
    expect(said(_scan), findsOneWidget);
    expect((await joint.state()).accountId, isNull);
  });

  testWidgets('without a QR code reader, only showing the code is offered', (
    tester,
  ) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    joint.scanner.supported = false;
    await joint.boot();
    await joint.openJoint();

    expect(said(_showQr), findsOneWidget);
    expect(said(_scan), findsNothing);
  });

  testWidgets('the screen speaks English', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.boot(locale: const Locale('en'));
    await joint.openJoint(tab: 'Sync');

    expect(said('The same joint account on two phones'), findsOneWidget);
    expect(said('Show my QR code'), findsOneWidget);
    expect(said("Scan the other phone's QR code"), findsOneWidget);
    expect(said(_showQr), findsNothing);
  });
}
