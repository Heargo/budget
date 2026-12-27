import 'dart:io';

import 'package:budget/data/link/discovery.dart';
import 'package:budget/data/link/lan_phone_link.dart';
import 'package:budget/data/link/pairing_session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_secret_store.dart';
import 'link_support.dart';

/// Pairing two real links on the loopback (ADR 0008, « Réseau »).
void main() {
  late InMemoryDiscovery discovery;

  setUp(() => discovery = InMemoryDiscovery());

  group('port and invitation', () {
    test('no port is open before start() nor after stop()', () async {
      final port = await freePort();
      final phone = LanPhoneLink(
        secrets: FakeSecretStore(),
        discovery: discovery,
        host: '127.0.0.1',
        port: port,
      );
      addTearDown(phone.stop);
      Future<Socket> connect() => Socket.connect('127.0.0.1', port);

      await expectLater(connect(), throwsA(isA<SocketException>()));
      expect(phone.invitation, isNull);

      await phone.start();
      (await connect()).destroy();
      expect(portOf(phone), port);

      await phone.stop();
      await expectLater(connect(), throwsA(isA<SocketException>()));
      expect(phone.invitation, isNull);

      await phone.start();
      (await connect()).destroy();
    });

    test('a port already taken falls back to a free one', () async {
      final taken = await ServerSocket.bind('127.0.0.1', 0);
      addTearDown(taken.close);
      final phone = await startPhone(discovery, port: taken.port);
      expect(portOf(phone), greaterThan(0));
      expect(portOf(phone), isNot(taken.port));
    });

    test('the fixed port is not the one of Nook', () {
      expect(LanPhoneLink.defaultPort, isNot(47821));
      expect(LanPhoneLink.defaultPort, inInclusiveRange(1024, 65535));
    });

    test('the invitation is a budget://pair link to the phone', () async {
      final phone = await startPhone(discovery);
      final text = phone.invitation!;
      expect(text, startsWith('budget://pair?'));
      final query = Uri.parse(text).queryParameters;
      expect(query['host'], '127.0.0.1');
      expect(int.parse(query['port']!), greaterThan(0));
      expect(query['fp'], matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(text, isNot(contains('PRIVATE')));
    });

    test('a QR code that is not a Budget invitation is refused', () async {
      final phone = await startPhone(discovery);
      final other = await startPhone(discovery);
      final asked = <Object>[];
      final sub = phone.pairingRequests.listen(asked.add);
      addTearDown(sub.cancel);
      final valid = phone.invitation!;
      for (final text in [
        '',
        'bonjour',
        'https://example.org/?id=1',
        valid.replaceFirst('budget://', 'nook://'),
        'budget://pair?id=a',
        valid.replaceFirst(RegExp(r'port=\d+'), 'port=none'),
      ]) {
        await expectLater(
          other.join(text).timeout(limit),
          throwsException,
          reason: text,
        );
      }
      expect(asked, isEmpty);
      expect(other.paired, isNull);
    });

    test('a QR code whose fingerprint is not the one of the certificate '
        'served is refused', () async {
      final phone = await startPhone(discovery);
      final other = await startPhone(discovery);
      final forged = phone.invitation!.replaceFirst(
        RegExp(r'fp=[0-9a-f]+'),
        'fp=${'0' * 64}',
      );
      await expectLater(other.join(forged).timeout(limit), throwsException);
      expect(other.paired, isNull);
      expect(phone.paired, isNull);
    });
  });

  group('codes and confirmation', () {
    test('both phones show the same 6 digit code', () async {
      final a = await startPhone(discovery);
      final b = await startPhone(discovery);
      final (mine, theirs) = await meet(a, b);
      expect(mine.code, matches(RegExp(r'^\d{6}$')));
      expect(theirs.code, mine.code);
      await mine.reject();
      await theirs.reject();
    });

    // Frozen vectors of nook_link (2026-12-17).
    test('the code is derived from both fingerprints and both nonces', () {
      expect(
        pairingCommit('aa11', 'n1'),
        '338a977f522915031d7c3dd782dda00f43086ac3a55d7c2ed8681a522686711e',
      );
      expect(pairingCode('bb22', 'aa11', 'n1', 'n2'), '165817');
      expect(pairingCode('aa11', 'bb22', 'n1', 'n2'), '165817');
      expect(pairingCode('aa11', 'bb22', 'n1', 'n3'), '730847');
    });

    test('both confirm: each phone remembers the other', () async {
      final a = await startPhone(discovery);
      final b = await startPhone(discovery);
      expect(a.paired, isNull);
      expect(b.paired, isNull);
      await pair(a, b);
      expect(a.paired, isNotNull);
      expect(b.paired, isNotNull);
    });

    for (final showerRejects in [true, false]) {
      final who = showerRejects ? 'the QR code phone' : 'the scanning phone';
      test('$who rejects: nothing is saved nor exchanged', () async {
        final storeA = FakeSecretStore();
        final storeB = FakeSecretStore();
        final a = await startPhone(discovery, secrets: storeA);
        final b = await startPhone(discovery, secrets: storeB);
        var answered = 0;
        a.responder = b.responder = (_) async => {'n': ++answered};
        final (mine, theirs) = await meet(a, b);
        final refuser = showerRejects ? mine : theirs;
        final other = showerRejects ? theirs : mine;

        final confirmed = other.confirm();
        await refuser.reject();

        expect(await confirmed.timeout(limit), isFalse);
        expect(a.paired, isNull);
        expect(b.paired, isNull);
        await expectLater(a.exchange({}).timeout(limit), unreachable);
        await expectLater(b.exchange({}).timeout(limit), unreachable);
        expect(answered, 0);
        await a.stop();
        await b.stop();
        expect((await startPhone(discovery, secrets: storeA)).paired, isNull);
        expect((await startPhone(discovery, secrets: storeB)).paired, isNull);
      });
    }

    test(
      'one confirmation alone pairs nobody and lets nothing through',
      () async {
        const wait = Duration(milliseconds: 600);
        final a = await startPhone(discovery, pairingTimeout: wait);
        final b = await startPhone(discovery, pairingTimeout: wait);
        var answered = 0;
        a.responder = (_) async => {'n': ++answered};
        final (_, theirs) = await meet(a, b);

        final confirmed = theirs.confirm();
        await expectLater(b.exchange({}).timeout(limit), unreachable);

        expect(await confirmed.timeout(limit), isFalse);
        expect(a.paired, isNull);
        expect(b.paired, isNull);
        expect(answered, 0);
      },
    );

    test('a third phone cannot pair while one is already paired', () async {
      final a = await startPhone(discovery);
      final qr = a.invitation!;
      final b = await startPhone(discovery);
      final c = await startPhone(discovery);
      await pair(a, b);
      final asked = <Object>[];
      final sub = a.pairingRequests.listen(asked.add);
      addTearDown(sub.cancel);

      var accepted = false;
      try {
        final attempt = await c.join(qr).timeout(limit);
        accepted = await attempt.confirm().timeout(limit);
      } on Exception {
        // Refused while connecting.
      }

      expect(accepted, isFalse);
      expect(c.paired, isNull);
      expect(asked, isEmpty);
      a.responder = (_) async => {'still': 'b'};
      expect(await b.exchange({}).timeout(limit), {'still': 'b'});
    });
  });

  group('secret store', () {
    test('the private key is kept there, and the identity survives a '
        'restart', () async {
      final store = FakeSecretStore();
      final a = await startPhone(discovery, secrets: store);
      final first = Uri.parse(a.invitation!).queryParameters;
      expect(store.values.values.join(), contains('PRIVATE KEY'));
      await a.stop();

      final again = await startPhone(discovery, secrets: store);
      final second = Uri.parse(again.invitation!).queryParameters;
      expect(second['fp'], first['fp']);
      expect(second['id'], first['id']);

      final other = await startPhone(discovery);
      expect(
        Uri.parse(other.invitation!).queryParameters['fp'],
        isNot(first['fp']),
      );
    });

    test('the paired phone is found again after both restart', () async {
      final storeA = FakeSecretStore();
      final storeB = FakeSecretStore();
      final a = await startPhone(discovery, secrets: storeA);
      final b = await startPhone(discovery, secrets: storeB);
      await pair(a, b);
      await a.stop();
      await b.stop();

      final a2 = await startPhone(discovery, secrets: storeA);
      final b2 = await startPhone(discovery, secrets: storeB);
      expect(a2.paired, isNotNull);
      expect(b2.paired, isNotNull);
      a2.responder = (Map<String, Object?> r) async => {'at': 'a', 'n': r['n']};
      b2.responder = (Map<String, Object?> r) async => {'at': 'b', 'n': r['n']};
      expect(await a2.exchange({'n': 1}).timeout(limit), {'at': 'b', 'n': 1});
      expect(await b2.exchange({'n': 2}).timeout(limit), {'at': 'a', 'n': 2});
    });

    test('a forgotten phone stays forgotten after a restart', () async {
      final store = FakeSecretStore();
      final a = await startPhone(discovery, secrets: store);
      final b = await startPhone(discovery);
      await pair(a, b);
      await a.forget();
      expect(a.paired, isNull);
      await a.stop();
      expect((await startPhone(discovery, secrets: store)).paired, isNull);
    });
  });
}
