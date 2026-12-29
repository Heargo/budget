/// A phone seen on the network.
class LinkDevice {
  const LinkDevice({
    required this.id,
    required this.name,
    required this.isDesktop,
    this.host,
    this.port,
  });

  final String id;
  final String name;
  final bool isDesktop;
  final String? host;
  final int? port;
}
