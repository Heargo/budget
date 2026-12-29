import 'package:budget/data/demo/demo_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/joint_screen.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('associate a second phone, receive an operation, settle a '
      'disagreement, stop sharing', (tester) async {
    // The default 640x480 Xvfb screen hides most of the screen and sheets.
    tallView(tester);
    final joint = await JointApp.create(tester);
    await joint.boot();

    await joint.openJoint();
    await tapOn(tester, said('Afficher mon QR code'));
    final theirs = await drive(
      tester,
      joint.other.sharing.join(joint.net.a.invitation!),
    );
    await settle(tester);
    final confirmed = joint.other.sharing.confirm(theirs);
    await tapOn(tester, said("C'est le même"));
    expect(await drive(tester, confirmed), isTrue);
    await drive(tester, joint.other.sharing.unite());
    await settle(tester);
    expect(said('Téléphone de Léa'), findsOneWidget);

    // An operation entered by Léa arrives.
    await drive(
      tester,
      joint.other.add('lea-1', -4200, day: 27, label: 'Marché de Léa'),
    );
    await drive(tester, joint.other.sync());
    await tapOn(tester, find.byTooltip('Accueil'));
    expect(find.text('Marché de Léa'), findsOneWidget);

    // Both change its amount while apart.
    joint.net.disconnect();
    await drive(tester, changeAmount(joint.app, 'lea-1', -4500));
    await drive(tester, joint.other.edit('lea-1', cents: -4800));
    joint.net.heal();
    await joint.openJoint();
    await tapOn(tester, said('Synchroniser maintenant'));
    await tapOn(tester, find.byKey(const Key('joint.conflict.lea-1')));
    await tapOn(tester, find.byKey(const Key('joint.choice.theirs')));
    await tapOn(tester, said('Garder cette version'));
    expect((await joint.op('lea-1'))!.amount.cents, -4800);
    await drive(tester, joint.other.sync());
    expect((await drive(tester, joint.other.op('lea-1')))!.amount.cents, -4800);

    await tapOn(tester, said('Arrêter le partage'));
    await tapOn(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Arrêter'),
      ),
    );
    expect(said('Afficher mon QR code'), findsOneWidget);
    expect((await joint.state()).accountId, isNull);
    expect((await joint.state()).disagreements, isEmpty);
    expect(await joint.op('lea-1'), isNotNull);
    expect((await joint.op('lea-1'))!.accountId, DemoData.jointAccountId);
  });
}
