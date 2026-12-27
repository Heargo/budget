import 'dart:async';
import 'dart:convert';

import 'package:budget/domain/sharing/phone_link.dart';

/// Where the connection breaks: before the request reaches the other phone,
/// or after it was handled, the response being lost.
enum Cut { request, response }

/// The Wi-Fi between two [FakePhoneLink]s. Every message goes through JSON
/// and is kept, as sent, in [messages].
class FakeNetwork {
  FakeNetwork() {
    a = FakePhoneLink._(this, 'phone-a', 'Pixel de Hugo');
    b = FakePhoneLink._(this, 'phone-b', 'Pixel de Léa');
  }

  late final FakePhoneLink a;
  late final FakePhoneLink b;

  /// Every request and response that left a phone, as JSON text.
  final messages = <String>[];

  /// The requests only, in order.
  final requests = <String>[];

  /// The two phones show different codes (someone is in between).
  bool codesDiffer = false;

  /// Run once, after the other phone answered and before the response
  /// arrives.
  Future<void> Function()? duringExchange;

  /// Applied to every response before it arrives.
  Map<String, Object?> Function(Map<String, Object?>)? tamperResponse;

  Cut? _cut;
  int _left = 0;
  bool _down = false;

  /// The [at]-th exchange from now breaks; nothing passes until [heal].
  void cut(Cut where, {int at = 1}) {
    _cut = where;
    _left = at;
  }

  /// No exchange passes until [heal].
  void disconnect() => _down = true;

  void heal() {
    _cut = null;
    _down = false;
  }

  FakePhoneLink _other(FakePhoneLink link) => identical(link, a) ? b : a;

  Future<Map<String, Object?>> _exchange(
    FakePhoneLink from,
    Map<String, Object?> request,
  ) async {
    final to = _other(from);
    final sent = jsonEncode(request);
    final responder = to._responder;
    if (_down ||
        from.paired == null ||
        to.paired == null ||
        !to.running ||
        responder == null) {
      throw const PhoneUnreachable();
    }
    messages.add(sent);
    requests.add(sent);
    Cut? broken;
    if (_cut != null && --_left == 0) {
      broken = _cut;
      _cut = null;
      _down = true;
    }
    if (broken == Cut.request) throw const PhoneUnreachable();
    final answer = jsonEncode(
      await responder(jsonDecode(sent) as Map<String, Object?>),
    );
    messages.add(answer);
    final during = duringExchange;
    duringExchange = null;
    await during?.call();
    if (broken == Cut.response) throw const PhoneUnreachable();
    final decoded = jsonDecode(answer) as Map<String, Object?>;
    return tamperResponse?.call(decoded) ?? decoded;
  }
}

class FakePhoneLink implements PhoneLink {
  FakePhoneLink._(this._network, this.id, this.name);

  final FakeNetwork _network;
  final String id;
  final String name;

  /// Whether the local server is listening.
  bool running = false;

  Future<Map<String, Object?>> Function(Map<String, Object?>)? _responder;
  PairedPhone? _paired;
  final _requests = StreamController<PairingAttempt>.broadcast();

  @override
  Future<void> start() async => running = true;

  @override
  Future<void> stop() async => running = false;

  @override
  String? get invitation => running ? 'invitation-of-$id' : null;

  @override
  Stream<PairingAttempt> get pairingRequests => _requests.stream;

  @override
  Future<PairingAttempt> join(String invitation) async {
    final other = _network._other(this);
    if (invitation != other.invitation) throw const PhoneUnreachable();
    running = true;
    final session = _Session();
    final mine = _Attempt(session, this, other, '482913');
    final theirs = _Attempt(
      session,
      other,
      this,
      _network.codesDiffer ? '105377' : '482913',
    );
    other._requests.add(theirs);
    return mine;
  }

  @override
  PairedPhone? get paired => _paired;

  @override
  Future<void> forget() async => _paired = null;

  @override
  Future<Map<String, Object?>> exchange(Map<String, Object?> request) =>
      _network._exchange(this, request);

  @override
  set responder(
    Future<Map<String, Object?>> Function(Map<String, Object?>)? handler,
  ) => _responder = handler;

  /// Hands [request] straight to this phone, as a paired peer would.
  Future<Map<String, Object?>> deliver(Map<String, Object?> request) =>
      _responder!(request);
}

class _Session {
  final confirmed = <String>{};
  final outcome = Completer<bool>();
}

class _Attempt implements PairingAttempt {
  _Attempt(this._session, this._self, this._peer, this.code);

  final _Session _session;
  final FakePhoneLink _self;
  final FakePhoneLink _peer;

  @override
  final String code;

  @override
  Future<bool> confirm() {
    if (_session.outcome.isCompleted) return _session.outcome.future;
    _session.confirmed.add(_self.id);
    if (_session.confirmed.length == 2) {
      _self._paired = PairedPhone(id: _peer.id, name: _peer.name);
      _peer._paired = PairedPhone(id: _self.id, name: _self.name);
      _session.outcome.complete(true);
    }
    return _session.outcome.future;
  }

  @override
  Future<void> reject() async {
    if (!_session.outcome.isCompleted) _session.outcome.complete(false);
  }
}
