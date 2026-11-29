import 'dart:convert';

import '../../domain/banking_key.dart';
import '../../domain/clock.dart';

String _b64(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');

String _json(Map<String, Object?> map) => _b64(utf8.encode(jsonEncode(map)));

/// An Enable Banking JWT (RS256), valid for one hour, signed through [key].
/// Throws [AuthDenied] or [KeyInvalidated] from [BankingKey.sign].
Future<String> buildBankingJwt({
  required BankingKey key,
  required String applicationId,
  required Clock clock,
}) async {
  final iat = clock.now().millisecondsSinceEpoch ~/ 1000;
  final header = _json({'alg': 'RS256', 'typ': 'JWT', 'kid': applicationId});
  final claims = _json({
    'iss': 'enablebanking.com',
    'aud': 'api.enablebanking.com',
    'iat': iat,
    'exp': iat + 3600,
  });
  final signature = await key.sign(utf8.encode('$header.$claims'));
  return '$header.$claims.${_b64(signature)}';
}
