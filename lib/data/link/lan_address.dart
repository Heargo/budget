import 'dart:io';

/// Prefixes of virtual interfaces (containers, VMs, VPN): their addresses cannot
/// be reached from another device of the local network.
const _virtualPrefixes = [
  'docker',
  'br-',
  'veth',
  'virbr',
  'vmnet',
  'vboxnet',
  'lxc',
  'lxd',
  'podman',
  'cni',
  'flannel',
  'tun',
  'tap',
  'wg',
  'tailscale',
  'zt',
];

/// True when [interfaceName] names a virtual interface (Docker, VM, VPN…).
bool isVirtualInterface(String interfaceName) {
  final name = interfaceName.toLowerCase();
  return _virtualPrefixes.any(name.startsWith);
}

/// IPv4 addresses to announce: those of the local network (neither loopback nor
/// virtual interface), else the other non loopback ones, else the loopback.
List<String> lanAddresses(
  Iterable<(String interface, InternetAddress address)> candidates,
) {
  final all = candidates
      .where((c) => c.$2.type == InternetAddressType.IPv4)
      .toList();
  final routable = [
    for (final c in all)
      if (!c.$2.isLoopback) c,
  ];
  final physical = [
    for (final c in routable)
      if (!isVirtualInterface(c.$1)) c.$2.address,
  ];
  if (physical.isNotEmpty) return physical;
  if (routable.isNotEmpty) return [for (final c in routable) c.$2.address];
  return [for (final c in all) c.$2.address];
}

/// Local IPv4 addresses of the device, filtered by [lanAddresses].
Future<List<String>> localLanAddresses() async {
  try {
    final interfaces = await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    );
    return lanAddresses([
      for (final i in interfaces)
        for (final a in i.addresses) (i.name, a),
    ]);
  } on Object {
    // Unreadable network interfaces: no known local address.
    return const [];
  }
}

/// Address to keep for a device announced by mDNS: the source of the packet when
/// it is one of the announced ones (it is reachable), else the first announced.
String chooseAnnouncedHost(List<String> announced, String source) {
  if (announced.isEmpty || announced.contains(source)) return source;
  return announced.first;
}
