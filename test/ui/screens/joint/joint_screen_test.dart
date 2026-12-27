import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/joint_screen.dart';

const _share = 'Partager avec un autre téléphone';
const _syncNow = 'Synchroniser maintenant';
const _keep = 'Garder cette version';

Future<JointApp> _shared(WidgetTester tester) async {
  tallView(tester);
  final joint = await JointApp.create(tester);
  await joint.share();
  await joint.boot();
  return joint;
}

Future<void> _card(WidgetTester tester) =>
    tapOn(tester, find.byTooltip('Comptes'));

void main() {
  testWidgets('the Sync tab leads to the joint account screen', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.boot();
    await tapOn(tester, find.byTooltip('Synchro'));

    expect(saidIn('sync.joint', 'Compte joint'), findsOneWidget);
    expect(saidIn('sync.joint', _share), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('sync.joint')));

    expect(said('Afficher mon QR code'), findsOneWidget);
  });

  testWidgets('« Modifier le compte » of a joint account leads to the screen, '
      'another account has no such entry', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.boot();
    await _card(tester);
    await tapOn(tester, find.byKey(const Key('account.edit.acc-current')));
    expect(find.byKey(const Key('account.share')), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    await tapOn(tester, find.byKey(const Key('account.edit.acc-joint')));
    expect(saidIn('account.share', _share), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('account.share')));

    expect(said('Afficher mon QR code'), findsOneWidget);
  });

  testWidgets('shared and up to date: state, last sync, and the entries say '
      'with whom', (tester) async {
    final joint = await _shared(tester);
    await _card(tester);
    expect(said('Partagé avec Léa · à jour'), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('account.edit.acc-joint')));
    expect(saidIn('account.share', 'Partagé avec Léa'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await settle(tester);

    await tapOn(tester, find.byTooltip('Synchro'));
    expect(saidIn('sync.joint', 'Téléphone de Léa · synchro'), findsOneWidget);
    await tapOn(tester, find.byKey(const Key('sync.joint')));

    expect(find.text('À jour'), findsOneWidget);
    expect(said('Téléphone de Léa'), findsOneWidget);
    expect(said('Dernière synchro'), findsOneWidget);
    expect(said('10:00'), findsOneWidget);
    expect(said(_syncNow), findsOneWidget);
    expect(said('introuvable'), findsNothing);
    expect(said('À choisir'), findsNothing);
    expect(joint.net.requests, isNotEmpty);
  });

  testWidgets('« Synchroniser maintenant » brings what the other phone has', (
    tester,
  ) async {
    final joint = await _shared(tester);
    await joint.openJoint();
    await drive(tester, joint.other.add('lea-1', -4200, label: 'Marché'));

    await tapOn(tester, said(_syncNow));

    expect(said('Compte joint à jour sur les deux téléphones'), findsOneWidget);
    expect((await joint.op('lea-1'))!.amount.cents, -4200);
  });

  testWidgets('the other phone not found: the screen says so and counts the '
      'changes waiting', (tester) async {
    final joint = await _shared(tester);
    joint.net.disconnect();
    await joint.spend(-1200, 'Pain');
    await joint.spend(-800, 'Lait');
    await joint.openJoint();

    await tapOn(tester, said(_syncNow));

    expect(find.text('Hors ligne'), findsOneWidget);
    expect(said('Téléphone de Léa introuvable.'), findsOneWidget);
    expect(
      said('2 modifications partiront à la prochaine synchro.'),
      findsOneWidget,
    );
    await tapOn(tester, find.byTooltip('Retour'));
    expect(
      saidIn('sync.joint', 'Téléphone de Léa · introuvable'),
      findsOneWidget,
    );
    await _card(tester);
    expect(said('Partagé avec Léa · hors ligne'), findsOneWidget);
  });

  testWidgets('a version of the app not understood asks for the update', (
    tester,
  ) async {
    final joint = await _shared(tester);
    await joint.openJoint();
    joint.net.tamperResponse = (r) => {...r, 'version': 99};

    await tapOn(tester, said(_syncNow));

    expect(find.byKey(const Key('joint.update')), findsOneWidget);
  });

  testWidgets('a disagreement shows both versions, none preselected, and the '
      'choice settles both phones', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await amountDisagreement(joint);
    await joint.boot();
    await _card(tester);
    expect(said('Partagé avec Léa · 1 à choisir'), findsOneWidget);
    await tapOn(tester, find.byTooltip('Synchro'));
    expect(
      find.descendant(
        of: find.byKey(const Key('sync.joint')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    await tapOn(tester, find.byKey(const Key('sync.joint')));

    expect(find.text('1 à choisir'), findsOneWidget);
    expect(said('À choisir'), findsWidgets);
    final row = find.byKey(const Key('joint.conflict.op-drive'));
    expect(
      saidIn(
        'joint.conflict.op-drive',
        'Montant différent sur les deux téléphones',
      ),
      findsOneWidget,
    );
    await tapOn(tester, row);

    expect(
      said('Le montant a changé sur les deux téléphones avant la synchro.'),
      findsOneWidget,
    );
    const mine = 'joint.choice.mine';
    const theirs = 'joint.choice.theirs';
    expect(saidIn(mine, 'Ce téléphone'), findsOneWidget);
    expect(saidIn(mine, '61,30 €'), findsOneWidget);
    expect(saidIn(mine, 'modifié à 10:00'), findsOneWidget);
    expect(saidIn(theirs, 'Léa'), findsOneWidget);
    expect(saidIn(theirs, '63,10 €'), findsOneWidget);
    expect(saidIn(theirs, 'modifié à 12:52'), findsOneWidget);
    for (final key in [mine, theirs]) {
      expect(
        tester.getSemantics(find.byKey(Key(key))),
        isSemantics(
          hasCheckedState: true,
          isChecked: false,
          isInMutuallyExclusiveGroup: true,
        ),
      );
    }
    expect(said("Le choix s'applique aux deux téléphones."), findsOneWidget);

    await tapOn(tester, said(_keep));
    expect(said('Choisissez une version'), findsOneWidget);
    expect((await joint.state()).disagreements, hasLength(1));

    await tapOn(tester, find.byKey(const Key(theirs)));
    await tapOn(tester, said(_keep));
    await settle(tester);

    expect(said('Choix appliqué aux deux téléphones'), findsOneWidget);
    expect(row, findsNothing);
    expect(find.text('À jour'), findsOneWidget);
    expect((await joint.op('op-drive'))!.amount.cents, -6310);
    await drive(tester, joint.other.sync());
    expect(
      (await drive(tester, joint.other.op('op-drive')))!.amount.cents,
      -6310,
    );
    expect((await drive(tester, joint.other.state())).disagreements, isEmpty);
  });

  testWidgets('deleted on the other phone, changed here: the choice is between '
      'keeping and deleting', (tester) async {
    tallView(tester);
    final joint = await JointApp.create(tester);
    await deletionDisagreement(joint);
    await joint.boot();
    await joint.openJoint();

    expect(
      saidIn(
        'joint.conflict.op-cine',
        "Supprimée sur l'autre téléphone, modifiée ici",
      ),
      findsOneWidget,
    );
    await tapOn(tester, find.byKey(const Key('joint.conflict.op-cine')));

    expect(saidIn('joint.choice.mine', 'La garder'), findsOneWidget);
    expect(saidIn('joint.choice.theirs', 'La supprimer'), findsOneWidget);
    expect(saidIn('joint.choice.theirs', 'supprimée'), findsOneWidget);

    await tapOn(tester, find.byKey(const Key('joint.choice.theirs')));
    await tapOn(tester, said(_keep));

    expect(await joint.op('op-cine'), isNull);
    await drive(tester, joint.other.sync());
    expect(await drive(tester, joint.other.op('op-cine')), isNull);
  });

  testWidgets('stopping asks first, then each phone keeps its copy', (
    tester,
  ) async {
    final joint = await _shared(tester);
    await joint.openJoint();

    await tapOn(tester, said('Arrêter le partage'));

    expect(said('Arrêter le partage ?'), findsOneWidget);
    expect(
      said('Chaque téléphone garde sa copie du compte joint'),
      findsOneWidget,
    );
    await tapOn(tester, said('Annuler'));
    expect((await joint.state()).accountId, DemoData.jointAccountId);

    await tapOn(tester, said('Arrêter le partage'));
    await tapOn(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Arrêter'),
      ),
    );

    expect(said('Partage arrêté · vos opérations restent ici'), findsOneWidget);
    expect(said('Afficher mon QR code'), findsOneWidget);
    expect((await joint.state()).accountId, isNull);
    expect((await drive(tester, joint.other.state())).accountId, isNull);
    expect(joint.net.a.running, isFalse);
  });
}
