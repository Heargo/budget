import 'dart:async';
import 'dart:io';

import 'discovery.dart';
import 'dns_codec.dart';
import 'lan_address.dart';
import 'link_device.dart';
import 'replay_value.dart';

/// mDNS discovery of `_budget._tcp` without a daemon: querier and responder over
/// a multicast UDP socket (224.0.0.251:5353).
class MdnsDiscovery implements LinkDiscovery {
  MdnsDiscovery({
    this.queryInterval = const Duration(seconds: 5),
    this.deviceLifetime = const Duration(seconds: 30),
    Future<RawDatagramSocket> Function()? openSocket,
  }) : _openSocket = openSocket ?? _bindSocket;

  static const serviceType = '_budget._tcp';

  final Duration queryInterval;
  final Duration deviceLifetime;

  /// Makes a socket already bound and joined to the multicast group.
  final Future<RawDatagramSocket> Function() _openSocket;

  static final _group = InternetAddress('224.0.0.251');
  static const _mdnsPort = 5353;
  static const _service = '$serviceType.local';

  final _found = ReplayValue<List<LinkDevice>>(const []);
  final _seenAt = <String, DateTime>{};
  final _announced = <String, LinkDevice>{};
  RawDatagramSocket? _socket;
  Future<RawDatagramSocket>? _opening;
  Timer? _queryTimer;
  var _listeners = 0;
  // Bumped by `stop`: a pending or delayed reopening that sees another one gives up.
  var _epoch = 0;
  Future<void>? _reopening;

  @override
  Stream<List<LinkDevice>> get devices =>
      Stream<List<LinkDevice>>.multi((controller) {
        final sub = _found.stream.listen(controller.add);
        _listeners++;
        unawaited(_startBrowsing().catchError(controller.addError));
        controller.onCancel = () {
          _listeners--;
          if (_listeners == 0) _queryTimer?.cancel();
          return sub.cancel();
        };
      });

  Future<void> _startBrowsing() async {
    await _open();
    _query();
    _schedule();
  }

  void _schedule() {
    _queryTimer?.cancel();
    _queryTimer = Timer.periodic(queryInterval, (_) {
      // No socket (reopening failed): retried on every tick.
      if (_socket == null) {
        unawaited(
          _open().then((_) => _query()).catchError((Object _) {
            // Network unavailable: the next tick retries.
          }),
        );
      } else {
        _query();
      }
      _expire();
    });
  }

  /// Reopens a lost socket, reannounces and queries at once. One run at a time.
  Future<void> _reopen() =>
      _reopening ??= _doReopen().whenComplete(() => _reopening = null);

  Future<void> _doReopen() async {
    final epoch = _epoch;
    _queryTimer?.cancel();
    _closeSocket();
    // The timer restarts before opening: if it fails, a later tick retries.
    if (_listeners > 0) _schedule();
    await _open();
    if (epoch != _epoch) return;
    if (_announced.isNotEmpty) {
      await _refreshAddresses();
      if (epoch != _epoch) return;
      for (final d in _announced.values) {
        _send(_records(d, ttl: 120));
        _send(_records(d, ttl: 120));
      }
    }
    _query();
  }

  void _closeSocket() {
    _socket?.close();
    _socket = null;
    _opening = null;
  }

  /// Socket failed or closed while discovery runs: reopened.
  void _onSocketLost(RawDatagramSocket lost) {
    if (_socket != lost) return;
    if (_listeners == 0 && _announced.isEmpty) return;
    final epoch = _epoch;
    Timer(const Duration(seconds: 1), () {
      if (epoch == _epoch && _socket == lost) {
        unawaited(
          _reopen().catchError((Object _) {
            // Network unavailable: the next tick retries.
          }),
        );
      }
    });
  }

  @override
  Future<void> announce(LinkDevice device) async {
    _announced[device.id] = device;
    await _open();
    await _refreshAddresses();
    // Removed or replaced while waiting: nothing to send after the goodbye.
    if (!identical(_announced[device.id], device)) return;
    _send(_records(device, ttl: 120));
    _send(_records(device, ttl: 120));
  }

  @override
  Future<void> unannounce(String id) async {
    final device = _announced.remove(id);
    if (device != null && _socket != null) _send(_records(device, ttl: 0));
  }

  Future<void> stop() async {
    _epoch++;
    _queryTimer?.cancel();
    for (final id in _announced.keys.toList()) {
      await unannounce(id);
    }
    RawDatagramSocket? socket = _socket;
    try {
      socket ??= await _opening;
    } on Object {
      // The opening had failed: nothing to close.
      socket = null;
    }
    socket?.close();
    _socket = null;
    _opening = null;
  }

  Future<RawDatagramSocket> _open() {
    final existing = _opening;
    if (existing != null) return existing;
    final opening = _bind();
    _opening = opening;
    // Registered before the callers: a failure clears `_opening` only when it is
    // still this opening.
    opening.then<void>(
      (_) {},
      onError: (Object _) {
        // The callers of _open get the error.
        if (identical(_opening, opening)) _opening = null;
      },
    );
    return opening;
  }

  static Future<RawDatagramSocket> _bindSocket() async {
    final socket = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      _mdnsPort,
      reuseAddress: true,
      reusePort: true,
    );
    try {
      socket
        ..multicastLoopback = true
        ..joinMulticast(_group);
    } on Object {
      socket.close();
      rethrow;
    }
    return socket;
  }

  Future<RawDatagramSocket> _bind() async {
    RawDatagramSocket? socket;
    try {
      socket = await _openSocket();
      final bound = socket;
      bound.listen(
        (event) {
          if (event != RawSocketEvent.read) return;
          Datagram? datagram;
          while ((datagram = bound.receive()) != null) {
            _onPacket(datagram!);
          }
        },
        onError: (Object _) {
          // Lost socket, reopened by _onSocketLost.
          _onSocketLost(bound);
        },
        onDone: () => _onSocketLost(bound),
      );
      _socket = bound;
      return bound;
    } on Object {
      socket?.close();
      rethrow;
    }
  }

  void _send(List<DnsRecord> records) =>
      _socket?.send(encodeResponse(records), _group, _mdnsPort);

  void _query() => _socket?.send(
    encodeQuery(_service, DnsRecord.typePtr),
    _group,
    _mdnsPort,
  );

  // --- Announcing -----------------------------------------------------------

  static String _instance(LinkDevice d) => '${d.id}.$_service';

  List<DnsRecord> _records(LinkDevice d, {required int ttl}) => [
    DnsRecord(
      name: _service,
      type: DnsRecord.typePtr,
      ttl: ttl,
      target: _instance(d),
    ),
    DnsRecord(
      name: _instance(d),
      type: DnsRecord.typeSrv,
      ttl: ttl,
      port: d.port ?? 0,
      target: '${d.id}.local',
    ),
    DnsRecord(
      name: _instance(d),
      type: DnsRecord.typeTxt,
      ttl: ttl,
      txt: {
        'id': d.id,
        'name': d.name,
        'type': d.isDesktop ? 'desktop' : 'mobile',
      },
    ),
    for (final address in _addresses)
      DnsRecord(
        name: '${d.id}.local',
        type: DnsRecord.typeA,
        ttl: ttl,
        address: address,
      ),
  ];

  /// Local IPv4 addresses, refreshed before each announcement or answer.
  var _addresses = <String>[];

  Future<void> _refreshAddresses() async {
    _addresses = await localLanAddresses();
  }

  // --- Receiving ------------------------------------------------------------

  void _onPacket(Datagram datagram) {
    final packet = decodePacket(datagram.data);
    if (packet == null) return;
    if (packet.isResponse) {
      _onResponse(packet, datagram.address.address);
    } else {
      _onQuery(packet);
    }
  }

  void _onQuery(DnsPacket packet) {
    if (_announced.isEmpty) return;
    final wanted = packet.questions.any(
      (q) =>
          q.name == _service ||
          _announced.values.any(
            (d) => q.name == _instance(d) || q.name == '${d.id}.local',
          ),
    );
    if (!wanted) return;
    // Our own looped back query gets an answer too, on purpose: it reminds the
    // others of our presence when a firewall hides their queries.
    _refreshAddresses().then((_) {
      for (final d in _announced.values) {
        _send(_records(d, ttl: 120));
      }
    });
  }

  void _onResponse(DnsPacket packet, String source) {
    final txts = {
      for (final r in packet.records)
        if (r.type == DnsRecord.typeTxt) r.name: r,
    };
    final srvs = {
      for (final r in packet.records)
        if (r.type == DnsRecord.typeSrv) r.name: r,
    };
    final addresses = <String, List<String>>{};
    for (final r in packet.records) {
      if (r.type == DnsRecord.typeA) (addresses[r.name] ??= []).add(r.address!);
    }
    var changed = false;
    final current = {for (final d in _found.value) d.id: d};

    for (final ptr in packet.records.where(
      (r) => r.type == DnsRecord.typePtr && r.name == _service,
    )) {
      final instance = ptr.target!;
      final id = instance.split('.').first;
      if (ptr.ttl == 0) {
        changed |= current.remove(id) != null;
        _seenAt.remove(id);
        continue;
      }
      final srv = srvs[instance];
      final txt = txts[instance]?.txt;
      if (srv == null || txt == null) continue;
      final device = LinkDevice(
        id: txt['id'] ?? id,
        name: txt['name'] ?? id,
        isDesktop: txt['type'] == 'desktop',
        host: chooseAnnouncedHost(addresses[srv.target] ?? const [], source),
        port: srv.port,
      );
      final before = current[device.id];
      _seenAt[device.id] = DateTime.now();
      if (before == null ||
          before.name != device.name ||
          before.host != device.host ||
          before.port != device.port) {
        current[device.id] = device;
        changed = true;
      }
    }
    if (changed) _found.value = List.unmodifiable(current.values);
  }

  void _expire() {
    final limit = DateTime.now().subtract(deviceLifetime);
    final stale = [
      for (final e in _seenAt.entries)
        if (e.value.isBefore(limit)) e.key,
    ];
    if (stale.isEmpty) return;
    for (final id in stale) {
      _seenAt.remove(id);
    }
    _found.value = List.unmodifiable([
      for (final d in _found.value)
        if (!stale.contains(d.id)) d,
    ]);
  }
}
