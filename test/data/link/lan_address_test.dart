import 'dart:io';

import 'package:budget/data/link/lan_address.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  (String, InternetAddress) iface(String name, String address) =>
      (name, InternetAddress(address));

  test('the Wi-Fi address is kept, loopback, VPN and containers are not', () {
    expect(
      lanAddresses([
        iface('lo', '127.0.0.1'),
        iface('wlan0', '192.168.1.21'),
        iface('tun0', '10.8.0.2'),
        iface('docker0', '172.17.0.1'),
      ]),
      ['192.168.1.21'],
    );
  });

  test('without a physical interface, the virtual one then the loopback', () {
    expect(
      lanAddresses([iface('lo', '127.0.0.1'), iface('tun0', '10.8.0.2')]),
      ['10.8.0.2'],
    );
    expect(lanAddresses([iface('lo', '127.0.0.1')]), ['127.0.0.1']);
  });

  test('the announced host is the source of the packet when announced', () {
    expect(
      chooseAnnouncedHost(['192.168.1.20', '172.17.0.1'], '172.17.0.1'),
      '172.17.0.1',
    );
    expect(
      chooseAnnouncedHost(['192.168.1.20', '172.17.0.1'], '10.0.0.9'),
      '192.168.1.20',
    );
    expect(chooseAnnouncedHost(const [], '192.168.1.20'), '192.168.1.20');
  });
}
