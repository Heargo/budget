/// Network failure: refused certificate, unexpected message, cut connection.
/// The message never holds anything received.
class LinkException implements Exception {
  const LinkException(this.message);

  final String message;

  @override
  String toString() => 'LinkException: $message';
}
