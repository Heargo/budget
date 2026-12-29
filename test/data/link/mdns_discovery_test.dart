import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:budget/data/link/dns_codec.dart';
import 'package:budget/data/link/link_device.dart';
import 'package:budget/data/link/mdns_discovery.dart';
import 'package:flutter_test/flutter_test.dart';

/// mDNS discovery on an in-memory multicast group: no real network.
void main() {
  late _Network network;
  late _Peer peer;
  setUp(() {
    network = _Network();
    peer = _Peer(network);
  });

  (MdnsDiscovery, _Port) discovery({
    Duration every = const Duration(hours: 1),
    Duration life = const Duration(hours: 1),
  }) {
    final port = _Port(network);
    final d = MdnsDiscovery(
      queryInterval: every,
      deviceLifetime: life,
      openSocket: port.open,
    );
    addTearDown(d.stop);
    return (d, port);
  }

  /// Listens to [d]; returns the latest list received.
  List<LinkDevice> Function() watch(MdnsDiscovery d) {
    var latest = const <LinkDevice>[];
    final sub = d.devices.listen((l) => latest = l);
    addTearDown(sub.cancel);
    return () => latest;
  }

  Future<void> eventually(bool Function() condition) async {
    final watch = Stopwatch()..start();
    while (!condition()) {
      if (watch.elapsed > const Duration(seconds: 5)) fail('never happened');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  const salon = LinkDevice(
    id: 'abc123',
    name: 'Salon',
    isDesktop: false,
    port: 45871,
  );

  bool hasPeer(List<LinkDevice> l) => l.any((d) => d.id == 'peer1');

  test('the service is not the one of Nook', () {
    expect(MdnsDiscovery.serviceType, '_budget._tcp');
  });

  test('a phone that answers is found with its address and port', () async {
    peer.answering = true;
    final (d, _) = discovery();
    final latest = watch(d);
    await eventually(() => hasPeer(latest()));
    expect(latest().single.host, '192.168.1.50');
    expect(latest().single.port, 45999);
  });

  test('its new address replaces the old one', () async {
    final (d, _) = discovery();
    final latest = watch(d);
    await pumpEventQueue();
    peer.announce();
    await eventually(() => hasPeer(latest()));
    peer.announce(address: '192.168.1.77', port: 46000);
    await eventually(() => latest().single.port == 46000);
    expect(latest(), hasLength(1));
    expect(latest().single.host, '192.168.1.77');
  });

  test('a goodbye removes it at once', () async {
    final (d, _) = discovery();
    final latest = watch(d);
    await pumpEventQueue();
    peer.announce();
    await eventually(() => hasPeer(latest()));
    peer.announce(ttl: 0);
    await eventually(() => latest().isEmpty);
  });

  test('a phone gone silent is removed after its lifetime', () async {
    peer.answering = true;
    final (d, _) = discovery(
      every: const Duration(milliseconds: 20),
      life: const Duration(milliseconds: 200),
    );
    final latest = watch(d);
    await eventually(() => hasPeer(latest()));
    peer.answering = false;
    await eventually(() => latest().isEmpty);
  });

  test('announce reaches the network, unannounce says goodbye', () async {
    final (d, _) = discovery();
    await d.announce(salon);
    await eventually(() => peer.announcementsOf('abc123') > 0);
    await d.unannounce('abc123');
    await eventually(() => peer.goodbyes.contains('abc123'));
  });

  test('stop closes the socket and sends no more query', () async {
    final (d, port) = discovery(every: const Duration(milliseconds: 10));
    watch(d);
    await pumpEventQueue();
    await d.stop();
    final sent = port.sent;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(port.sent, sent);
    expect(port.sockets.where((s) => !s.closed), isEmpty);
  });

  test('a lost socket is reopened, reannounces and finds again', () async {
    final (d, port) = discovery();
    final latest = watch(d);
    await d.announce(salon);
    await pumpEventQueue();
    final before = peer.announcementsOf('abc123');
    peer.answering = true;

    port.sockets.single.fail();
    await eventually(() => hasPeer(latest()));

    expect(port.sockets.map((s) => s.closed), [true, false]);
    expect(peer.announcementsOf('abc123'), greaterThan(before));
  });

  test('network down on reopening: it retries until it is back', () async {
    final (d, port) = discovery(every: const Duration(milliseconds: 20));
    final latest = watch(d);
    await pumpEventQueue();
    port.down = true;
    port.sockets.single.fail();
    await eventually(() => port.calls > 2);
    peer.answering = true;
    port.down = false;
    await eventually(() => hasPeer(latest()));
  });
}

/// In-memory multicast group: what a socket sends reaches all, itself included (`multicastLoopback`).
class _Network {
  final sockets = <_FakeSocket>[];

  _FakeSocket join() {
    final socket = _FakeSocket(this);
    sockets.add(socket);
    return socket;
  }

  void send(List<int> data) {
    final datagram = Datagram(
      Uint8List.fromList(data),
      InternetAddress('192.168.1.50'),
      5353,
    );
    for (final s in sockets) {
      s.deliver(datagram);
    }
  }
}

/// Opens the sockets of one discovery, and keeps them.
class _Port {
  _Port(this.network);

  final _Network network;
  final sockets = <_FakeSocket>[];
  var calls = 0;

  /// Network unavailable: opening fails.
  var down = false;

  int get sent => sockets.fold(0, (n, s) => n + s.sent);

  Future<RawDatagramSocket> open() async {
    calls++;
    if (down) throw const SocketException('network unavailable');
    final socket = network.join();
    sockets.add(socket);
    return socket;
  }
}

/// Another device driven by hand: counts what it sees, answers if [answering].
class _Peer {
  _Peer(_Network network) : _socket = network.join() {
    _socket.listen((event) {
      Datagram? d;
      while ((d = _socket.receive()) != null) {
        _onPacket(decodePacket(d!.data)!);
      }
    });
  }

  static const _service = '_budget._tcp.local';

  final _FakeSocket _socket;
  final _announced = <String, int>{};
  final goodbyes = <String>{};
  var queries = 0;
  var answering = false;

  /// Announcements seen for [id].
  int announcementsOf(String id) => _announced[id] ?? 0;

  void _onPacket(DnsPacket packet) {
    if (packet.isResponse) {
      for (final r in packet.records) {
        if (r.type == DnsRecord.typePtr && r.name == _service && r.ttl > 0) {
          _announced.update(
            r.target!.split('.').first,
            (n) => n + 1,
            ifAbsent: () => 1,
          );
        }
        if (r.type == DnsRecord.typePtr && r.name == _service && r.ttl == 0) {
          goodbyes.add(r.target!.split('.').first);
        }
      }
    } else if (packet.questions.any((q) => q.name == _service)) {
      queries++;
      if (answering) announce();
    }
  }

  void announce({
    String address = '192.168.1.50',
    int port = 45999,
    int ttl = 120,
  }) => _socket.send(
    encodeResponse([
      DnsRecord(
        name: _service,
        type: DnsRecord.typePtr,
        ttl: ttl,
        target: 'peer1._budget._tcp.local',
      ),
      DnsRecord(
        name: 'peer1._budget._tcp.local',
        type: DnsRecord.typeSrv,
        ttl: ttl,
        port: port,
        target: 'peer1.local',
      ),
      const DnsRecord(
        name: 'peer1._budget._tcp.local',
        type: DnsRecord.typeTxt,
        ttl: 120,
        txt: {'id': 'peer1', 'name': 'Pair', 'type': 'mobile'},
      ),
      DnsRecord(
        name: 'peer1.local',
        type: DnsRecord.typeA,
        ttl: ttl,
        address: address,
      ),
    ]),
    InternetAddress('224.0.0.251'),
    5353,
  );
}

/// A socket without network, wired to its [_Network].
class _FakeSocket extends Stream<RawSocketEvent> implements RawDatagramSocket {
  _FakeSocket(this._network);

  final _Network _network;
  final _events = StreamController<RawSocketEvent>();
  final _received = Queue<Datagram>();
  var closed = false;
  var sent = 0;

  void deliver(Datagram datagram) {
    if (closed) return;
    _received.add(datagram);
    _events.add(RawSocketEvent.read);
  }

  void fail() => _events.addError(const SocketException('interface lost'));

  @override
  StreamSubscription<RawSocketEvent> listen(
    void Function(RawSocketEvent event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => _events.stream.listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  Datagram? receive() => _received.isEmpty ? null : _received.removeFirst();

  @override
  int send(List<int> buffer, InternetAddress address, int port) {
    if (closed) return 0;
    sent++;
    _network.send(buffer);
    return buffer.length;
  }

  @override
  void close() {
    closed = true;
    unawaited(_events.close());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
