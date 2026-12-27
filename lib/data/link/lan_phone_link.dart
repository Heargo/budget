import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../domain/secret_store.dart';
import '../../domain/sharing/phone_link.dart';
import 'discovery.dart';
import 'frame_reader.dart';
import 'lan_address.dart';
import 'link_device.dart';
import 'link_exception.dart';
import 'link_identity.dart';
import 'link_invitation.dart';
import 'mdns_discovery.dart';
import 'message_codec.dart';
import 'multicast_lock.dart';
import 'pairing_session.dart';

/// [PhoneLink] on the local network (ADR 0008): TLS server with a pinned
/// certificate, discovery, pairing with one phone, requests and answers.
///
/// Nothing received and no secret is ever logged.
///
/// [host] is the listening address (every interface when null) and, when given,
/// the announced one. [port] is the wished port; when taken, a free one is used.
/// [maxMessageBytes] bounds what this phone receives.
class LanPhoneLink implements PhoneLink {
  LanPhoneLink({
    required this._secrets,
    required this._discovery,
    this.host,
    this.port = defaultPort,
    this.headerTimeout = const Duration(seconds: 10),
    this.pairingTimeout = const Duration(minutes: 2),
    this.syncResponseTimeout = const Duration(minutes: 1),
    this.syncClientMargin = const Duration(seconds: 15),
    this.maxMessageBytes = 16 * 1024 * 1024,
    this.discoveryWait = const Duration(seconds: 3),
    this._multicastLock = const AndroidMulticastLock(),
  });

  /// Not the port of Nook: both apps may run on one phone.
  static const defaultPort = 47831;

  static const _identityKey = 'sharing.identity';
  static const _pairedKey = 'sharing.paired_phone';
  static const _maxPendingPairings = 5;

  final SecretStore _secrets;
  final LinkDiscovery _discovery;
  final MulticastLock _multicastLock;
  final String? host;
  final int port;

  /// Time given to a peer to send each control line.
  final Duration headerTimeout;

  /// Time given to both users to compare the code.
  final Duration pairingTimeout;

  /// Time given to answer a request; the caller waits [syncClientMargin] more.
  final Duration syncResponseTimeout, syncClientMargin;
  final int maxMessageBytes;

  /// Time [exchange] waits for the paired phone to be discovered.
  final Duration discoveryWait;

  @override
  Future<Map<String, Object?>> Function(Map<String, Object?> request)?
  responder;

  final _requests = StreamController<PairingAttempt>.broadcast();
  final _sockets = <Socket>{};

  /// Sockets carrying requests, both ways: [forget] cuts them.
  final _syncSockets = <Socket>{};
  final _attempts = <SocketPairingAttempt>{};
  var _pendingPairings = 0;

  LinkIdentity? _identity;
  _Peer? _peer;
  SecurityContext? _context;
  SecureServerSocket? _server;
  String? _announcedHost;
  StreamSubscription<List<LinkDevice>>? _browsing;

  /// [start] and [stop] run one after the other.
  Future<void> _lifecycle = Future.value();

  @override
  PairedPhone? get paired {
    final peer = _peer;
    return peer == null ? null : PairedPhone(id: peer.id);
  }

  @override
  Stream<PairingAttempt> get pairingRequests => _requests.stream;

  @override
  String? get invitation {
    final server = _server;
    final identity = _identity;
    final address = _announcedHost;
    if (server == null || identity == null || address == null) return null;
    return LinkInvitation(
      id: identity.id,
      host: address,
      port: server.port,
      fingerprint: identity.fingerprint,
    ).encode();
  }

  @override
  Future<void> start() => _serially(_start);

  @override
  Future<void> stop() => _serially(_stop);

  Future<void> _serially(Future<void> Function() action) {
    final result = _lifecycle.then((_) => action());
    _lifecycle = result.then(
      (_) {},
      onError: (Object _) {
        // The caller gets the error through `result`.
      },
    );
    return result;
  }

  Future<void> _start() async {
    if (_server != null) return;
    final identity = _identity ??= await _loadIdentity();
    _peer = await _loadPeer();
    final context = _context = identity.securityContext();
    final peer = _peer;
    if (peer != null) _trust(context, peer);
    await _multicastLock.acquire();
    try {
      final server = await _bind(context, port).catchError(
        // Wished port taken: any free one.
        (Object _) => _bind(context, 0),
        test: (e) => port != 0 && e is SocketException,
      );
      _server = server;
      server.listen(
        _onConnection,
        onError: (Object _) {
          // Failed incoming connection, already closed by the peer.
        },
      );
      final address = _announcedHost = host ?? await _localAddress();
      _browsing = _discovery.devices.listen(
        (_) {},
        onError: (Object _) {
          // Network unavailable: the discovery retries by itself.
        },
      );
      try {
        await _discovery.announce(
          LinkDevice(
            id: identity.id,
            name: 'Budget',
            isDesktop: false,
            host: address,
            port: server.port,
          ),
        );
      } on SocketException {
        // No multicast on this network: the invitation still reaches us.
      }
    } on Object {
      await _stop();
      rethrow;
    }
  }

  Future<void> _stop() async {
    final server = _server;
    _server = null;
    _announcedHost = null;
    await _browsing?.cancel();
    _browsing = null;
    final identity = _identity;
    if (identity != null) await _discovery.unannounce(identity.id);
    final discovery = _discovery;
    if (discovery is MdnsDiscovery) await discovery.stop();
    for (final attempt in _attempts.toList()) {
      await attempt.reject();
    }
    _attempts.clear();
    await server?.close();
    for (final socket in _sockets.toList()) {
      socket.destroy();
    }
    _sockets.clear();
    _syncSockets.clear();
    await _multicastLock.release();
  }

  @override
  Future<void> forget() async {
    _peer = null;
    for (final socket in _syncSockets.toList()) {
      socket.destroy();
    }
    await _secrets.delete(_pairedKey);
  }

  Future<LinkIdentity> _loadIdentity() async {
    final stored = await _secrets.read(_identityKey);
    if (stored != null) {
      try {
        return LinkIdentity.restore(stored);
      } on Object {
        // Unreadable: a new identity, the phones have to pair again.
      }
    }
    final identity = LinkIdentity.generate();
    await _secrets.write(_identityKey, identity.serialize());
    return identity;
  }

  Future<_Peer?> _loadPeer() async {
    final stored = await _secrets.read(_pairedKey);
    if (stored == null) return null;
    try {
      final json = jsonDecode(stored) as Map<String, dynamic>;
      return _Peer(json['id'] as String, json['cert'] as String);
    } on Object {
      return null;
    }
  }

  /// The server accepts, in TLS, only the certificate of the paired phone.
  void _trust(SecurityContext context, _Peer peer) {
    try {
      context.setTrustedCertificatesBytes(utf8.encode(peer.certificate));
    } on TlsException {
      // Already trusted.
    }
  }

  /// Saves [peer] as the paired phone; false when another one was saved since
  /// the pairing began, or the link stopped.
  Future<bool> _remember(_Peer peer) async {
    final context = _context;
    if (_server == null || context == null || _peer != null) return false;
    _trust(context, peer);
    _peer = peer;
    await _secrets.write(
      _pairedKey,
      jsonEncode({'id': peer.id, 'cert': peer.certificate}),
    );
    return true;
  }

  Future<SecureServerSocket> _bind(SecurityContext context, int port) =>
      SecureServerSocket.bind(
        host ?? InternetAddress.anyIPv4,
        port,
        context,
        requestClientCertificate: true,
        requireClientCertificate: false,
      );

  static Future<String> _localAddress() async {
    final addresses = await localLanAddresses();
    return addresses.isEmpty
        ? InternetAddress.loopbackIPv4.address
        : addresses.first;
  }

  void _track(Socket socket) {
    _sockets.add(socket);
    unawaited(
      socket.done
          .then(
            (_) {},
            onError: (Object _) {
              // Cut by the peer.
            },
          )
          .whenComplete(() {
            _sockets.remove(socket);
            _syncSockets.remove(socket);
          }),
    );
  }

  // --- Server ---------------------------------------------------------------

  Future<void> _onConnection(SecureSocket socket) async {
    _track(socket);
    final reader = FrameReader(socket);
    try {
      final certificate = socket.peerCertificate;
      final header = jsonDecode(
        await reader.readLine(timeout: headerTimeout) ?? '',
      ) as Map<String, dynamic>;
      switch (header['t']) {
        case 'pair':
          await _onPairingRequest(header, socket, reader);
        case 'sync':
          await _onSync(
            certificate == null
                ? null
                : LinkIdentity.fingerprintOf(certificate.der),
            socket,
            reader,
          );
        default:
          throw const LinkException('unknown message');
      }
    } on Object {
      // Broken exchange or unexpected message: the connection is closed.
      socket.destroy();
    }
  }

  /// One request and its answer, for the paired phone only.
  Future<void> _onSync(
    String? fingerprint,
    SecureSocket socket,
    FrameReader reader,
  ) async {
    final answer = responder;
    if (answer == null ||
        fingerprint == null ||
        fingerprint != _peer?.fingerprint) {
      socket.write('no\n');
      await socket.flush();
      await socket.close();
      return;
    }
    _syncSockets.add(socket);
    socket.write('ok\n');
    await socket.flush();
    final request = await readMessage(
      reader,
      maxBytes: maxMessageBytes,
      headerTimeout: headerTimeout,
      bodyTimeout: syncResponseTimeout,
    );
    // Forgotten while the request was coming.
    if (fingerprint != _peer?.fingerprint) {
      throw const LinkException('unpaired');
    }
    final response = await answer(request).timeout(syncResponseTimeout);
    if (!_syncSockets.contains(socket)) return;
    writeMessage(socket, response);
    await socket.flush();
    await socket.close();
  }

  /// The client commits to its certificate before revealing it, then proves it
  /// owns the key by signing a transcript holding our fingerprint. Without both,
  /// the connection is closed and nothing is shown.
  Future<void> _onPairingRequest(
    Map<String, dynamic> header,
    SecureSocket socket,
    FrameReader reader,
  ) async {
    final identity = _identity!;
    if (_peer != null) throw const LinkException('already paired');
    if (_pendingPairings >= _maxPendingPairings) {
      throw const LinkException('too many pairing requests');
    }
    _pendingPairings++;
    unawaited(
      socket.done
          .then(
            (_) {},
            onError: (Object _) {
              // Cut by the peer.
            },
          )
          .whenComplete(() => _pendingPairings--),
    );
    final id = header['id'] as String;
    final commit = header['commit'] as String;
    final nonce = LinkIdentity.randomNonce();
    socket.write('${jsonEncode({'nonce': nonce})}\n');
    await socket.flush();
    final reveal = jsonDecode(
      await reader.readLine(timeout: headerTimeout) ?? '',
    ) as Map<String, dynamic>;
    final pem = reveal['cert'] as String;
    final fingerprint = LinkIdentity.fingerprintOfPem(pem);
    final clientNonce = reveal['nonce'] as String;
    final transcript = pairingTranscript(
      identity.fingerprint,
      clientNonce,
      nonce,
      commit,
    );
    if (commit != pairingCommit(fingerprint, clientNonce) ||
        !LinkIdentity.verify(
          pem,
          utf8.encode(transcript),
          reveal['sig'] as String,
        )) {
      throw const LinkException('pairing without proof');
    }
    _requests.add(
      _attempt(
        _Peer(id, pem),
        pairingCode(identity.fingerprint, fingerprint, clientNonce, nonce),
        socket,
        reader,
      ),
    );
  }

  SocketPairingAttempt _attempt(
    _Peer peer,
    String code,
    SecureSocket socket,
    FrameReader reader,
  ) {
    final attempt = SocketPairingAttempt(
      code: code,
      socket: socket,
      reader: reader,
      onPaired: () => _remember(peer),
      timeout: pairingTimeout,
    );
    _attempts.add(attempt);
    return attempt;
  }

  // --- Client ---------------------------------------------------------------

  @override
  Future<PairingAttempt> join(String invitation) async {
    final target = LinkInvitation.parse(invitation);
    if (target == null) throw const LinkException('not an invitation');
    final identity = _identity;
    if (_server == null || identity == null) {
      throw const LinkException('not started');
    }
    if (_peer != null) throw const LinkException('already paired');
    SecureSocket? socket;
    try {
      // No client certificate: the other phone does not know it yet. The one it
      // serves must be the one of the QR code.
      socket = await _connect(
        target.host,
        target.port,
        fingerprint: target.fingerprint,
        context: SecurityContext(withTrustedRoots: false),
      );
      final reader = FrameReader(socket);
      final certificate = socket.peerCertificate!.pem;
      final nonce = LinkIdentity.randomNonce();
      // 1. Commit to (certificate, nonce) without revealing anything.
      final commit = pairingCommit(identity.fingerprint, nonce);
      socket.write(
        '${jsonEncode({'t': 'pair', 'id': identity.id, 'commit': commit})}\n',
      );
      await socket.flush();
      // 2. The server gives its nonce, 3. we reveal and prove.
      final reply = jsonDecode(
        await reader.readLine(timeout: headerTimeout) ?? '',
      ) as Map<String, dynamic>;
      final serverNonce = reply['nonce'] as String;
      final transcript = pairingTranscript(
        target.fingerprint,
        nonce,
        serverNonce,
        commit,
      );
      final reveal = {
        'cert': identity.certificatePem,
        'nonce': nonce,
        'sig': identity.sign(utf8.encode(transcript)),
      };
      socket.write('${jsonEncode(reveal)}\n');
      await socket.flush();
      return _attempt(
        _Peer(target.id, certificate),
        pairingCode(
          identity.fingerprint,
          target.fingerprint,
          nonce,
          serverNonce,
        ),
        socket,
        reader,
      );
    } on Object catch (e) {
      socket?.destroy();
      if (e is LinkException) rethrow;
      throw LinkException('pairing failed: ${e.runtimeType}');
    }
  }

  @override
  Future<Map<String, Object?>> exchange(Map<String, Object?> request) async {
    SecureSocket? socket;
    try {
      final peer = _peer;
      final context = _context;
      if (_server == null || context == null || peer == null) {
        throw const PhoneUnreachable();
      }
      final device = await _find(peer.id);
      if (_server == null || !identical(_peer, peer)) {
        throw const PhoneUnreachable();
      }
      socket = await _connect(
        device.host!,
        device.port!,
        fingerprint: peer.fingerprint,
        context: context,
      );
      _syncSockets.add(socket);
      // Forgotten while connecting.
      if (!identical(_peer, peer)) throw const PhoneUnreachable();
      final reader = FrameReader(socket);
      socket.write('${jsonEncode({'t': 'sync'})}\n');
      await socket.flush();
      if (await reader.readLine(timeout: headerTimeout) != 'ok') {
        throw const PhoneUnreachable();
      }
      writeMessage(socket, request);
      await socket.flush();
      final wait = syncResponseTimeout + syncClientMargin;
      return await readMessage(
        reader,
        maxBytes: maxMessageBytes,
        headerTimeout: wait,
        bodyTimeout: wait,
      );
    } on Object {
      throw const PhoneUnreachable();
    } finally {
      socket?.destroy();
    }
  }

  /// The paired phone on the network, waiting [discoveryWait] for it.
  Future<LinkDevice> _find(String id) async {
    final found = Completer<LinkDevice>();
    final subscription = _discovery.devices.listen((devices) {
      for (final d in devices) {
        if (d.id == id &&
            d.host != null &&
            d.port != null &&
            !found.isCompleted) {
          found.complete(d);
        }
      }
    }, onError: (Object _) {});
    try {
      return await found.future.timeout(discoveryWait);
    } finally {
      await subscription.cancel();
    }
  }

  /// TLS connection accepting only the certificate of [fingerprint].
  Future<SecureSocket> _connect(
    String address,
    int port, {
    required String fingerprint,
    required SecurityContext context,
  }) async {
    bool expected(X509Certificate certificate) =>
        LinkIdentity.fingerprintOf(certificate.der) == fingerprint;
    final socket = await SecureSocket.connect(
      address,
      port,
      context: context,
      timeout: headerTimeout,
      onBadCertificate: expected,
    );
    _track(socket);
    final certificate = socket.peerCertificate;
    if (certificate == null || !expected(certificate)) {
      socket.destroy();
      throw const LinkException('unexpected certificate');
    }
    return socket;
  }
}

/// The paired phone as kept in the secure storage.
class _Peer {
  _Peer(this.id, this.certificate)
    : fingerprint = LinkIdentity.fingerprintOfPem(certificate);

  final String id;
  final String certificate;
  final String fingerprint;
}
