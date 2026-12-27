import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../domain/sharing/phone_link.dart';
import 'frame_reader.dart';

/// Commitment of the client: hash of its certificate fingerprint and nonce, sent
/// before the nonce of the server.
String pairingCommit(String fingerprint, String clientNonce) =>
    sha256.convert(utf8.encode('$fingerprint|$clientNonce')).toString();

/// Six digit code, the same on both sides: from both fingerprints (sorted) and
/// both nonces. The client committed before knowing the nonce of the server, so
/// a man in the middle has one chance in 10^6.
String pairingCode(
  String fingerprintA,
  String fingerprintB,
  String clientNonce,
  String serverNonce,
) {
  final sorted = [fingerprintA, fingerprintB]..sort();
  final digest = sha256
      .convert(utf8.encode('${sorted.join(':')}|$clientNonce|$serverNonce'))
      .bytes;
  final value =
      (digest[0] << 24) | (digest[1] << 16) | (digest[2] << 8) | digest[3];
  return (value % 1000000).toString().padLeft(6, '0');
}

/// Text the client signs to prove it owns its certificate: tied to the server
/// fingerprint seen in TLS, both nonces and the commitment, it cannot be
/// replayed nor relayed to another server.
String pairingTranscript(
  String serverFingerprint,
  String clientNonce,
  String serverNonce,
  String commit,
) => 'budget-pair-v1|$serverFingerprint|$clientNonce|$serverNonce|$commit';

/// [PairingAttempt] over a TLS socket.
class SocketPairingAttempt implements PairingAttempt {
  SocketPairingAttempt({
    required this.code,
    required this._socket,
    required this._reader,
    required this._onPaired,
    required this._timeout,
  }) {
    _idle = Timer(_timeout, () => unawaited(reject()));
  }

  @override
  final String code;

  final SecureSocket _socket;
  final FrameReader _reader;

  /// Saves the pairing; false when it is refused at the last moment.
  final Future<bool> Function() _onPaired;
  final Duration _timeout;
  late final Timer _idle;
  Future<bool>? _confirmation;
  var _rejected = false;

  @override
  Future<bool> confirm() => _confirmation ??= _confirm();

  Future<bool> _confirm() async {
    var accepted = false;
    try {
      if (!_rejected) {
        _socket.write('confirm\n');
        await _socket.flush();
        accepted = await _reader.readLine().timeout(_timeout) == 'confirm';
      }
    } on Object {
      // No confirmation in time: the pairing is refused.
    }
    _idle.cancel();
    if (accepted) {
      accepted = await _onPaired();
    } else if (!_rejected) {
      await _tellRejection();
    }
    await _close();
    return accepted;
  }

  @override
  Future<void> reject() async {
    if (_confirmation != null || _rejected) return;
    _rejected = true;
    _idle.cancel();
    await _tellRejection();
    await _close();
  }

  Future<void> _tellRejection() async {
    try {
      _socket.write('reject\n');
      await _socket.flush();
    } on Object {
      // The other phone already left.
    }
  }

  Future<void> _close() async {
    try {
      await _socket.close();
    } on Object {
      _socket.destroy();
    }
  }
}
