import 'dart:math';
import 'dart:typed_data';

import 'package:budget/data/link/dns_codec.dart';
import 'package:flutter_test/flutter_test.dart';

List<int> _header({int questions = 0, int records = 0}) => [
  ...[0, 0, 0x84, 0],
  ...[questions >> 8, questions & 0xff, records >> 8, records & 0xff],
  ...[0, 0, 0, 0],
];

/// A record at the root name, of [type], announcing [length] bytes.
List<int> _record(int type, List<int> data, {int? length}) {
  final n = length ?? data.length;
  return [
    0,
    type >> 8,
    type & 0xff,
    0,
    1,
    0,
    0,
    0,
    60,
    n >> 8,
    n & 0xff,
    ...data,
  ];
}

/// Packets of the local network, from anyone: never an exception nor a huge job.
void main() {
  final valid = encodeResponse(const [
    DnsRecord(
      name: '_budget._tcp.local',
      type: DnsRecord.typePtr,
      ttl: 60,
      target: 'a._budget._tcp.local',
    ),
    DnsRecord(
      name: 'a._budget._tcp.local',
      type: DnsRecord.typeSrv,
      ttl: 60,
      port: 4242,
      target: 'a.local',
    ),
    DnsRecord(
      name: 'a._budget._tcp.local',
      type: DnsRecord.typeTxt,
      ttl: 60,
      txt: {'id': 'a', 'name': 'Téléphone'},
    ),
    DnsRecord(
      name: 'a.local',
      type: DnsRecord.typeA,
      ttl: 60,
      address: '192.168.1.2',
    ),
  ]);

  test('an encoded response is read back', () {
    final packet = decodePacket(valid)!;
    expect(packet.isResponse, isTrue);
    expect(packet.records, hasLength(4));
    expect(packet.records[0].target, 'a._budget._tcp.local');
    expect(packet.records[1].port, 4242);
    expect(packet.records[2].txt, {'id': 'a', 'name': 'Téléphone'});
    expect(packet.records[3].address, '192.168.1.2');
  });

  test('a truncated packet is ignored, wherever it is cut', () {
    for (var n = 0; n < valid.length; n++) {
      expect(decodePacket(valid.sublist(0, n)), isNull, reason: '$n bytes');
    }
  });

  test('a compression loop or a pointer out of the packet is ignored', () {
    for (final name in [
      [0xc0, 12],
      [0xc0, 14, 0xc0, 12],
      [1, 0x61, 0xc0, 12],
      [0xff, 0xff],
    ]) {
      expect(
        decodePacket([..._header(questions: 1), ...name, 0, 12, 0, 1]),
        isNull,
        reason: '$name',
      );
    }
  });

  test('lying lengths and counts are ignored', () {
    expect(decodePacket(_header(questions: 0xffff, records: 0xffff)), isNull);
    for (final record in [
      _record(DnsRecord.typeA, [1, 2]),
      _record(DnsRecord.typeTxt, [200, 0x61], length: 2),
      _record(DnsRecord.typeTxt, [1, 0x61], length: 900),
    ]) {
      expect(decodePacket([..._header(records: 1), ...record]), isNull);
    }
  });

  test('a name over 255 bytes is ignored', () {
    List<int> named(int labels) => [
      ..._header(questions: 1),
      for (var i = 0; i < labels; i++) ...[63, ...List.filled(63, 0x61)],
      ...[0, 0, 12, 0, 1],
    ];
    expect(decodePacket(named(3)), isNotNull);
    expect(decodePacket(named(4)), isNull);
  });

  test('random and damaged packets never throw', () {
    for (var seed = 0; seed < 3000; seed++) {
      final random = Random(seed);
      final noise = List.generate(
        random.nextInt(300),
        (_) => random.nextInt(256),
      );
      expect(() => decodePacket(noise), returnsNormally, reason: 'seed $seed');
      final broken = Uint8List.fromList(valid);
      for (var i = 0; i < 3; i++) {
        broken[random.nextInt(broken.length)] = random.nextInt(256);
      }
      expect(() => decodePacket(broken), returnsNormally, reason: 'seed $seed');
    }
  });
}
