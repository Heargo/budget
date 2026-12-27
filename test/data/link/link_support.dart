import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:budget/data/link/discovery.dart';
import 'package:budget/data/link/lan_phone_link.dart';
import 'package:budget/domain/sharing/phone_link.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_secret_store.dart';

/// Upper bound of any network step on the loopback: a hang fails the test.
const limit = Duration(seconds: 10);

final unreachable = throwsA(isA<PhoneUnreachable>());

/// A real link on the loopback, with a free port and a fake discovery,
/// stopped at the end of the test.
Future<LanPhoneLink> startPhone(
  InMemoryDiscovery discovery, {
  FakeSecretStore? secrets,
  int port = 0,
  Duration? headerTimeout,
  Duration? pairingTimeout,
  Duration? syncResponseTimeout,
  Duration? syncClientMargin,
  int? maxMessageBytes,
}) async {
  final phone = LanPhoneLink(
    secrets: secrets ?? FakeSecretStore(),
    discovery: discovery,
    host: '127.0.0.1',
    port: port,
    headerTimeout: headerTimeout ?? const Duration(seconds: 5),
    pairingTimeout: pairingTimeout ?? const Duration(seconds: 5),
    syncResponseTimeout: syncResponseTimeout ?? const Duration(seconds: 5),
    syncClientMargin: syncClientMargin ?? const Duration(seconds: 1),
    maxMessageBytes: maxMessageBytes ?? 4 * 1024 * 1024,
  );
  addTearDown(phone.stop);
  await phone.start();
  return phone;
}

/// [joiner] scans the QR code of [shower]; both attempts, not yet confirmed.
/// Returns (attempt of the shower, attempt of the joiner).
Future<(PairingAttempt, PairingAttempt)> meet(
  LanPhoneLink shower,
  LanPhoneLink joiner,
) async {
  final incoming = shower.pairingRequests.first;
  final theirs = await joiner.join(shower.invitation!).timeout(limit);
  return (await incoming.timeout(limit), theirs);
}

/// Pairs both phones, each one confirming.
Future<void> pair(LanPhoneLink shower, LanPhoneLink joiner) async {
  final (a, b) = await meet(shower, joiner);
  final results = await Future.wait<bool>([a.confirm(), b.confirm()])
      .timeout(limit);
  expect(results, [true, true]);
}

/// A free TCP port of the loopback.
Future<int> freePort() async {
  final probe = await ServerSocket.bind('127.0.0.1', 0);
  final port = probe.port;
  await probe.close();
  return port;
}

/// The port carried by the QR code of [phone].
int portOf(LanPhoneLink phone) =>
    int.parse(Uri.parse(phone.invitation!).queryParameters['port']!);

/// A TLS context with a self-signed certificate that no phone ever paired with.
Future<SecurityContext> strangerContext() async {
  final dir = Directory.systemTemp.createTempSync('budget_link');
  try {
    final r = await Process.run('openssl', [
      'req', '-x509', '-newkey', 'ec', //
      '-pkeyopt', 'ec_paramgen_curve:prime256v1', '-nodes',
      '-keyout', '${dir.path}/key.pem', '-out', '${dir.path}/cert.pem',
      '-days', '1', '-subj', '/CN=stranger',
    ]);
    if (r.exitCode != 0) throw StateError('openssl req: ${r.stderr}');
    return SecurityContext(withTrustedRoots: false)
      ..useCertificateChain('${dir.path}/cert.pem')
      ..usePrivateKey('${dir.path}/key.pem');
  } finally {
    dir.deleteSync(recursive: true);
  }
}

/// A raw TLS client of the server listening on [port].
Future<SecureSocket> rawConnect(int port, {SecurityContext? context}) async {
  final socket = await SecureSocket.connect(
    '127.0.0.1',
    port,
    context: context ?? SecurityContext(withTrustedRoots: false),
    onBadCertificate: (_) => true,
  );
  // Writing to a server that already hung up is not a failure of the test.
  unawaited(socket.done.then<void>((_) {}, onError: (Object _) {}));
  return socket;
}

/// What the server sends until it closes; ends with `<open>` when it does not.
Future<String> readAll(
  Socket socket, {
  Duration within = const Duration(seconds: 3),
}) async {
  final out = <int>[];
  try {
    await socket.forEach(out.addAll).timeout(within);
  } on TimeoutException {
    return '${utf8.decode(out, allowMalformed: true)}<open>';
  } on Object {
    // Reset by the server: closed.
  }
  return utf8.decode(out, allowMalformed: true);
}
