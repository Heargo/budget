/// What the QR code carries: how to reach the phone and check its certificate.
class LinkInvitation {
  const LinkInvitation({
    required this.id,
    required this.host,
    required this.port,
    required this.fingerprint,
  });

  final String id;
  final String host;
  final int port;
  final String fingerprint;

  static final _fingerprint = RegExp(r'^[0-9a-f]{64}$');

  /// `budget://pair?…`.
  String encode() => Uri(
    scheme: 'budget',
    host: 'pair',
    queryParameters: {
      'id': id,
      'host': host,
      'port': '$port',
      'fp': fingerprint,
    },
  ).toString();

  /// Reads back an [encode] text; null when invalid or incomplete.
  static LinkInvitation? parse(String text) {
    final uri = Uri.tryParse(text.trim());
    if (uri == null || uri.scheme != 'budget' || uri.host != 'pair') {
      return null;
    }
    final Map<String, String> query;
    try {
      query = uri.queryParameters;
    } on FormatException {
      return null;
    }
    final id = query['id'] ?? '';
    final host = query['host'] ?? '';
    final port = int.tryParse(query['port'] ?? '') ?? 0;
    final fingerprint = query['fp'] ?? '';
    if (id.isEmpty || host.isEmpty || port < 1 || port > 65535) return null;
    if (!_fingerprint.hasMatch(fingerprint)) return null;
    return LinkInvitation(
      id: id,
      host: host,
      port: port,
      fingerprint: fingerprint,
    );
  }
}
