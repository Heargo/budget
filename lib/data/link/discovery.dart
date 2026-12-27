import 'link_device.dart';
import 'replay_value.dart';

/// Discovery of nearby phones: mDNS, or in memory for tests.
abstract interface class LinkDiscovery {
  /// Announced devices: the current list on subscription, then each change.
  Stream<List<LinkDevice>> get devices;

  /// Announces [device] to the others.
  Future<void> announce(LinkDevice device);

  /// Withdraws the announcement of the device [id].
  Future<void> unannounce(String id);
}

/// Links of one process see each other through the same instance.
class InMemoryDiscovery implements LinkDiscovery {
  final _devices = ReplayValue<List<LinkDevice>>(const []);

  @override
  Stream<List<LinkDevice>> get devices => _devices.stream;

  @override
  Future<void> announce(LinkDevice device) async {
    _devices.value = [
      for (final d in _devices.value)
        if (d.id != device.id) d,
      device,
    ];
  }

  @override
  Future<void> unannounce(String id) async {
    _devices.value = [
      for (final d in _devices.value)
        if (d.id != id) d,
    ];
  }
}
