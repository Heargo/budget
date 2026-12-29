import 'dart:convert';

import 'package:budget/application/backup.dart';
import 'package:budget/application/sharing.dart';
import 'package:budget/domain/backup/backup_codec.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/two_phones.dart';

Future<TwoPhones> _paired() async {
  final t = await TwoPhones.create();
  await t.a.add('a-x', -3000, account: 'a-joint');
  await t.pair();
  return t;
}

Future<String> _export(Phone phone) async =>
    BackupCodec.encode(await exportBackup(phone.ref));

void main() {
  test('stopping: each phone keeps its copy, nothing passes any more, the '
      'other one learns it', () async {
    final t = await _paired();

    await t.a.sharing.stop();

    expect((await t.a.state()).accountId, isNull);
    expect(t.net.a.paired, isNull);
    expect(t.net.a.running, isFalse);
    await t.b.add('b-after', -100, account: 'b-joint');
    expect(await t.b.sync(), isNot(SyncOutcome.done));
    expect((await t.b.state()).accountId, isNull);
    expect(await t.a.ops('a-joint'), hasLength(1));
    expect(await t.b.ops('b-joint'), hasLength(2));
  });

  test(
    'stopping while the other is away: its later changes do not pass',
    () async {
      final t = await _paired();
      t.net.disconnect();
      await t.a.sharing.stop();
      t.net.heal();
      await t.b.add('b-after', -100, account: 'b-joint');

      expect(await t.b.sync(), isNot(SyncOutcome.done));

      expect(await t.a.ops('a-joint'), hasLength(1));
    },
  );

  test('resuming with nothing shared does not listen', () async {
    final t = await TwoPhones.create();

    await t.a.sharing.resume();

    expect(t.net.a.running, isFalse);
    expect((await t.a.state()).accountId, isNull);
  });

  test('the backup holds the persons, never the association', () async {
    final t = await TwoPhones.create();
    await t.a.add('a-x', -3000, account: 'a-joint');
    final before = await _export(t.a);

    await t.pair();
    await t.a.sync();

    // B had nothing to bring: the file of A has not moved, so it holds
    // neither the pairing, nor a key, nor the agreed state.
    expect(await _export(t.a), before);
    expect(before, contains(leaId));
    for (final phone in [t.a, t.b]) {
      final json = await _export(phone);
      expect(json, isNot(contains('phone-a')));
      expect(json, isNot(contains('phone-b')));
      expect(json, isNot(contains('Pixel')));
      expect(json, isNot(contains('invitation')));
      expect(
        (jsonDecode(json) as Map<String, Object?>).keys,
        (jsonDecode(before) as Map<String, Object?>).keys,
      );
    }
  });

  test('restoring a backup stops the share: old data does not come back to '
      'the other phone', () async {
    final t = await _paired();
    final backup = await _export(t.a);
    await t.a.add('a-later', -100);
    await t.a.sync();

    await restoreBackup(t.a.ref, BackupCodec.decode(backup));

    expect((await t.a.state()).accountId, isNull);
    expect((await t.a.state()).disagreements, isEmpty);
    expect(t.net.a.paired, isNull);
    expect(await t.b.sync(), isNot(SyncOutcome.done));
    expect(await t.a.sync(), isNot(SyncOutcome.done));
    expect(await t.b.ops('b-joint'), hasLength(2));
    expect(await t.a.ops('a-joint'), hasLength(1));
  });
}
