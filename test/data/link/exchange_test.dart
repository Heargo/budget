import 'dart:async';
import 'dart:io';

import 'package:budget/data/link/discovery.dart';
import 'package:budget/data/link/lan_phone_link.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_secret_store.dart';
import 'link_support.dart';

/// Keeps announcing a phone that left: the other still has its old address.
class _StaleDiscovery extends InMemoryDiscovery {
  @override
  Future<void> unannounce(String id) async {}
}

/// Requests and responses between two paired phones, on the pinned channel.
void main() {
  late InMemoryDiscovery discovery;

  setUp(() => discovery = InMemoryDiscovery());

  /// Two paired phones; B answers with what it received.
  Future<(LanPhoneLink, LanPhoneLink)> pairedPhones() async {
    final a = await startPhone(discovery);
    final b = await startPhone(discovery);
    await pair(a, b);
    b.responder = (request) async => {'echo': request['n']};
    return (a, b);
  }

  test('each phone sends requests and gets the answers of the other', () async {
    final (a, b) = await pairedPhones();
    a.responder = (request) async => {'from a': request['n']};
    expect(await a.exchange({'n': 1}).timeout(limit), {'echo': 1});
    expect(await b.exchange({'n': 2}).timeout(limit), {'from a': 2});
    expect(await a.exchange({'n': 3}).timeout(limit), {'echo': 3});
  });

  test('a large state (300 Ko) passes both ways', () async {
    final (a, b) = await pairedPhones();
    final big = 'é' * 150000;
    b.responder = (request) async => {'back': request['data']};
    final response = await a.exchange({'data': big}).timeout(limit);
    expect(response['back'], big);
  });

  group('refused', () {
    test('without a pairing, an exchange reaches nobody', () async {
      final a = await startPhone(discovery);
      final b = await startPhone(discovery);
      var called = false;
      b.responder = (_) async {
        called = true;
        return {};
      };
      await expectLater(a.exchange({'n': 1}).timeout(limit), unreachable);
      expect(called, isFalse);
    });

    test('a phone without a responder answers nothing', () async {
      final a = await startPhone(discovery);
      final b = await startPhone(discovery);
      await pair(a, b);
      await expectLater(a.exchange({'n': 1}).timeout(limit), unreachable);
    });

    test('an unknown certificate, or none, is refused by the server', () async {
      final a = await startPhone(discovery);
      final port = portOf(a);
      final b = await startPhone(discovery);
      await pair(a, b);
      var called = false;
      a.responder = (_) async {
        called = true;
        return {};
      };

      for (final context in [null, await strangerContext()]) {
        var reply = '';
        try {
          final socket = await rawConnect(port, context: context);
          socket.write('{"t":"sync"}\n{"n":1}\n');
          reply = await readAll(socket);
        } on Object {
          // Refused during the TLS handshake.
        }
        expect(reply, isNot(contains('ok')));
      }
      expect(called, isFalse);
    });

    test('a server with another certificate at the address of the paired '
        'phone receives nothing', () async {
      final stale = _StaleDiscovery();
      final a = await startPhone(stale);
      final b = await startPhone(stale);
      final port = portOf(b);
      await pair(b, a);
      await b.stop();

      final impostor = await SecureServerSocket.bind(
        '127.0.0.1',
        port,
        await strangerContext(),
      );
      addTearDown(impostor.close);
      final received = <int>[];
      impostor.listen(
        (socket) => socket.listen(received.addAll, onError: (Object _) {}),
        onError: (Object _) {},
      );

      await expectLater(a.exchange({'secret': 42}).timeout(limit), unreachable);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(received, isEmpty);
    });

    test('after forget(), the other phone is refused', () async {
      final (a, b) = await pairedPhones();
      var called = false;
      a.responder = (_) async {
        called = true;
        return {};
      };

      await a.forget();

      await expectLater(b.exchange({'n': 1}).timeout(limit), unreachable);
      await expectLater(a.exchange({'n': 1}).timeout(limit), unreachable);
      expect(called, isFalse);
    });

    test('forget() cuts the exchange under way', () async {
      final (a, b) = await pairedPhones();
      final started = Completer<void>();
      final release = Completer<Map<String, Object?>>();
      addTearDown(() => release.complete({}));
      b.responder = (_) {
        started.complete();
        return release.future;
      };
      final failed = expectLater(
        a.exchange({'n': 1}).timeout(const Duration(seconds: 3)),
        unreachable,
      );
      await started.future.timeout(limit);
      await b.forget();
      await failed;
    });
  });

  group('bounds', () {
    test('a request over the limit is refused before the responder', () async {
      final a = await startPhone(discovery);
      final b = await startPhone(discovery, maxMessageBytes: 1024);
      await pair(a, b);
      var called = 0;
      b.responder = (_) async {
        called++;
        return {};
      };
      await expectLater(
        a.exchange({'data': 'x' * 2000}).timeout(limit),
        unreachable,
      );
      expect(called, 0);
      expect(await a.exchange({'data': 'x'}).timeout(limit), isEmpty);
    });

    test('a response over the limit is refused', () async {
      final a = await startPhone(discovery, maxMessageBytes: 1024);
      final b = await startPhone(discovery);
      await pair(a, b);
      b.responder = (_) async => {'data': 'x' * 2000};
      await expectLater(a.exchange({}).timeout(limit), unreachable);
    });

    test('a header line over 64 Ko closes the connection', () async {
      final a = await startPhone(discovery);
      final socket = await rawConnect(portOf(a));
      try {
        for (var i = 0; i < 5; i++) {
          socket.write('a' * 20000);
          await socket.flush();
        }
      } on Object {
        // Already closed by the server.
      }
      expect(await readAll(socket), isNot(contains('<open>')));
    });

    test('a mute client is disconnected after the header delay', () async {
      final a = await startPhone(
        discovery,
        headerTimeout: const Duration(milliseconds: 300),
      );
      final socket = await rawConnect(portOf(a));
      expect(await readAll(socket), isNot(contains('<open>')));
    });
  });

  group('delays', () {
    test('a responder that never answers is cut after its delay', () async {
      final a = await startPhone(discovery);
      final b = await startPhone(
        discovery,
        syncResponseTimeout: const Duration(milliseconds: 300),
      );
      await pair(a, b);
      final release = Completer<Map<String, Object?>>();
      addTearDown(() => release.complete({}));
      b.responder = (_) => release.future;
      // Well under the delay of A (5 s): the cut comes from B.
      await expectLater(
        a.exchange({}).timeout(const Duration(seconds: 3)),
        unreachable,
      );
    });

    test('the caller waits the response delay plus its margin', () async {
      final a = await startPhone(
        discovery,
        syncResponseTimeout: const Duration(milliseconds: 100),
        syncClientMargin: const Duration(seconds: 3),
      );
      final b = await startPhone(discovery);
      await pair(a, b);
      b.responder = (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        return {'late': true};
      };
      expect(await a.exchange({}).timeout(limit), {'late': true});
    });
  });

  group('cuts and addresses', () {
    test(
      'a failing responder cuts the exchange, the next one passes',
      () async {
        final (a, b) = await pairedPhones();
        b.responder = (_) async => throw StateError('boum');
        await expectLater(a.exchange({}).timeout(limit), unreachable);
        b.responder = (_) async => {'ok': true};
        expect(await a.exchange({}).timeout(limit), {'ok': true});
      },
    );

    test('the other phone stopped during an exchange, then back on another '
        'port, is reached again', () async {
      final storeB = FakeSecretStore();
      final a = await startPhone(discovery);
      final b = await startPhone(discovery, secrets: storeB);
      final oldPort = portOf(b);
      await pair(b, a);
      final started = Completer<void>();
      final release = Completer<Map<String, Object?>>();
      addTearDown(() => release.complete({}));
      b.responder = (_) {
        started.complete();
        return release.future;
      };
      final failed = expectLater(a.exchange({}).timeout(limit), unreachable);
      await started.future.timeout(limit);
      await b.stop();
      await failed;
      await expectLater(a.exchange({}).timeout(limit), unreachable);

      // The old port stays taken, so the phone comes back elsewhere.
      final squatter = await ServerSocket.bind('127.0.0.1', oldPort);
      addTearDown(squatter.close);
      final back = await startPhone(discovery, secrets: storeB);
      back.responder = (_) async => {'back': true};
      expect(await a.exchange({}).timeout(limit), {'back': true});
    });
  });
}
