import 'package:flutter_test/flutter_test.dart';

import '../helpers/joint_screen.dart' show changeAmount;
import '../helpers/two_phones.dart';

void main() {
  test('the state gives the last successful sync and says when the other '
      'phone was not found', () async {
    final phones = await TwoPhones.create();
    await phones.pair();
    phones.a.clock.value = DateTime(2026, 11, 27, 11, 30);
    await phones.a.sync();
    expect((await phones.a.state()).lastSync, DateTime(2026, 11, 27, 11, 30));
    expect((await phones.a.state()).unreachable, isFalse);

    phones.net.disconnect();
    phones.a.clock.value = DateTime(2026, 11, 27, 14);
    await phones.a.sync();

    expect((await phones.a.state()).unreachable, isTrue);
    expect((await phones.a.state()).lastSync, DateTime(2026, 11, 27, 11, 30));

    phones.net.heal();
    await phones.a.sync();
    expect((await phones.a.state()).unreachable, isFalse);
    expect((await phones.a.state()).lastSync, DateTime(2026, 11, 27, 14));
  });

  test('a disagreement gives both versions and when each was made', () async {
    final phones = await TwoPhones.create();
    await phones.pair();
    await phones.a.add('op', -6000, label: 'Courses drive');
    await phones.a.sync();
    phones.net.disconnect();
    phones.a.clock.value = DateTime(2026, 11, 27, 12, 40);
    await changeAmount(phones.a.container, 'op', -6130);
    phones.b.clock.value = DateTime(2026, 11, 27, 12, 52);
    await changeAmount(phones.b.container, 'op', -6310);
    phones.net.heal();
    await phones.a.sync();

    final d = (await phones.a.state()).disagreements.single;

    expect(d.label, 'Courses drive');
    expect(d.mine!.amount!.cents, -6130);
    expect(d.mine!.changedAt, DateTime(2026, 11, 27, 12, 40));
    expect(d.theirs!.amount!.cents, -6310);
    expect(d.theirs!.changedAt, DateTime(2026, 11, 27, 12, 52));
  });

  test('the summary names the other person and the shared account', () async {
    final phones = await TwoPhones.create();
    await phones.associate();

    final summary = await phones.b.sharing.preview(accountId: 'b-joint');

    expect(summary.otherName, 'Hugo');
    expect(summary.accountName, 'Maison commune');
  });
}
