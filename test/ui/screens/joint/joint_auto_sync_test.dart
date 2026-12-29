import 'package:budget/application/entry.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/money.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/joint_screen.dart';

Future<JointApp> _shared(WidgetTester tester) async {
  final joint = await JointApp.create(tester);
  await joint.share();
  await joint.boot();
  await _wait(tester);
  return joint;
}

/// Longer than the delay that groups close changes.
Future<void> _wait(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 6));
  await settle(tester);
}

Future<List<String>> _labels(WidgetTester tester, JointApp joint) async => [
  for (final t in await drive(tester, joint.other.ops())) t.label,
];

Future<void> _lifecycle(
  WidgetTester tester,
  List<AppLifecycleState> states,
) async {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await settle(tester);
}

void main() {
  testWidgets('at launch the shared account is synced', (tester) async {
    final joint = await JointApp.create(tester);
    await joint.share();
    await tester.runAsync(
      () => joint.other.add('lea-1', -4200, label: 'Marché'),
    );

    await joint.boot();

    expect(joint.link.starts, greaterThan(0));
    expect(joint.link.exchanges, greaterThan(0));
    expect((await joint.op('lea-1'))!.amount.cents, -4200);
  });

  testWidgets('without a share, the link is never started', (tester) async {
    final joint = await JointApp.create(tester);
    await joint.boot();
    await joint.spend(-1200, 'Pain');
    await _wait(tester);

    expect(joint.link.starts, 0);
    expect(joint.link.exchanges, 0);
    expect(joint.net.a.running, isFalse);
  });

  testWidgets('a change of the joint account is synced, and close changes make '
      'one sync', (tester) async {
    final joint = await _shared(tester);
    var before = joint.link.exchanges;
    await joint.spend(-1000, 'Un');
    await _wait(tester);
    final one = joint.link.exchanges - before;
    expect(one, greaterThan(0));
    expect(await _labels(tester, joint), contains('Un'));

    before = joint.link.exchanges;
    for (final label in ['Deux', 'Trois', 'Quatre']) {
      await joint.spend(-1000, label);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await _wait(tester);

    expect(joint.link.exchanges - before, one);
    expect(
      await _labels(tester, joint),
      containsAll(<String>['Deux', 'Trois', 'Quatre']),
    );
  });

  testWidgets('a change of another account does not sync', (tester) async {
    final joint = await _shared(tester);
    final before = joint.link.exchanges;
    expect(before, greaterThan(0));

    await drive(
      tester,
      addTransaction(
        repository: joint.app.read(transactionRepositoryProvider),
        clock: joint.app.read(clockProvider),
        accountId: DemoData.currentAccountId,
        amount: const Money(-1500),
        label: 'Perso',
      ),
    );
    await _wait(tester);

    expect(joint.link.exchanges, before);
  });

  testWidgets('what the sync writes does not start another one', (
    tester,
  ) async {
    final joint = await _shared(tester);
    final before = joint.link.exchanges;
    expect(before, greaterThan(0));
    await drive(tester, joint.other.add('lea-1', -4200, label: 'Marché'));

    await drive(tester, joint.other.sync());
    await _wait(tester);
    await _wait(tester);

    expect(await joint.op('lea-1'), isNotNull);
    expect(joint.link.exchanges, before);
  });

  testWidgets('in the background the app does not listen, and it resumes and '
      'syncs when it comes back', (tester) async {
    final joint = await _shared(tester);
    expect(joint.net.a.running, isTrue);

    await _lifecycle(tester, const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);

    expect(joint.link.stops, greaterThan(0));
    expect(joint.net.a.running, isFalse);
    final before = joint.link.exchanges;
    await joint.spend(-1200, 'En veille');
    await _wait(tester);
    expect(joint.link.exchanges, before);

    await _lifecycle(tester, const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await _wait(tester);

    expect(joint.net.a.running, isTrue);
    expect(joint.link.exchanges, greaterThan(before));
    expect(await _labels(tester, joint), contains('En veille'));
  });
}
