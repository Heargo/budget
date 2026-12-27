import 'dart:convert';
import 'dart:typed_data';

/// DNS record, the subset needed by `_budget._tcp`: PTR, SRV, TXT, A.
class DnsRecord {
  const DnsRecord({
    required this.name,
    required this.type,
    required this.ttl,
    this.target,
    this.port,
    this.txt,
    this.address,
  });

  static const typeA = 1;
  static const typePtr = 12;
  static const typeTxt = 16;
  static const typeSrv = 33;
  static const typeAny = 255;

  final String name;
  final int type;
  final int ttl;

  /// PTR: instance name. SRV: host name.
  final String? target;
  final int? port;
  final Map<String, String>? txt;
  final String? address;
}

/// A decoded mDNS packet: questions (type, name) and records.
class DnsPacket {
  const DnsPacket({
    required this.isResponse,
    required this.questions,
    required this.records,
  });

  final bool isResponse;
  final List<({String name, int type})> questions;
  final List<DnsRecord> records;
}

Uint8List encodeQuery(String name, int type) {
  final out = BytesBuilder()
    ..add([0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0])
    ..add(_encodeName(name))
    ..add([type >> 8, type & 0xff, 0, 1]);
  return out.toBytes();
}

Uint8List encodeResponse(List<DnsRecord> records) {
  final out = BytesBuilder()
    ..add([
      0,
      0,
      0x84,
      0,
      0,
      0,
      records.length >> 8,
      records.length & 0xff,
      0,
      0,
      0,
      0,
    ]);
  for (final r in records) {
    final data = _encodeData(r);
    out
      ..add(_encodeName(r.name))
      // Class IN with the cache flush bit, except for the shared PTR.
      ..add([
        r.type >> 8,
        r.type & 0xff,
        r.type == DnsRecord.typePtr ? 0 : 0x80,
        1,
      ])
      ..add(_u32(r.ttl))
      ..add([data.length >> 8, data.length & 0xff])
      ..add(data);
  }
  return out.toBytes();
}

Uint8List _encodeData(DnsRecord r) {
  switch (r.type) {
    case DnsRecord.typePtr:
      return _encodeName(r.target!);
    case DnsRecord.typeSrv:
      return (BytesBuilder()
            ..add([0, 0, 0, 0, r.port! >> 8, r.port! & 0xff])
            ..add(_encodeName(r.target!)))
          .toBytes();
    case DnsRecord.typeTxt:
      final b = BytesBuilder();
      for (final e in r.txt!.entries) {
        final bytes = utf8.encode('${e.key}=${e.value}');
        final cut = bytes.length > 255 ? bytes.sublist(0, 255) : bytes;
        b
          ..addByte(cut.length)
          ..add(cut);
      }
      return b.toBytes();
    case DnsRecord.typeA:
      return Uint8List.fromList(r.address!.split('.').map(int.parse).toList());
  }
  throw ArgumentError('unsupported DNS type: ${r.type}');
}

Uint8List _u32(int v) => Uint8List.fromList([
  v >> 24 & 0xff,
  v >> 16 & 0xff,
  v >> 8 & 0xff,
  v & 0xff,
]);

Uint8List _encodeName(String name) {
  final b = BytesBuilder();
  for (final label in name.split('.')) {
    if (label.isEmpty) continue;
    final bytes = utf8.encode(label);
    b
      ..addByte(bytes.length)
      ..add(bytes);
  }
  b.addByte(0);
  return b.toBytes();
}

/// Decodes a packet; null when malformed.
DnsPacket? decodePacket(List<int> data) {
  try {
    return _decode(Uint8List.fromList(data));
  } on Object {
    // Unreadable packet from the network: ignored.
    return null;
  }
}

DnsPacket _decode(Uint8List d) {
  int u16(int o) => d[o] << 8 | d[o + 1];
  final flags = u16(2);
  final qd = u16(4);
  final rrs = u16(6) + u16(8) + u16(10);
  var offset = 12;
  final questions = <({String name, int type})>[];
  for (var i = 0; i < qd; i++) {
    final (name, next) = _readName(d, offset);
    questions.add((name: name, type: u16(next)));
    offset = next + 4;
  }
  final records = <DnsRecord>[];
  for (var i = 0; i < rrs; i++) {
    final (name, next) = _readName(d, offset);
    final type = u16(next);
    final ttl = u16(next + 4) << 16 | u16(next + 6);
    final length = u16(next + 8);
    final start = next + 10;
    offset = start + length;
    switch (type) {
      case DnsRecord.typePtr:
        records.add(
          DnsRecord(
            name: name,
            type: type,
            ttl: ttl,
            target: _readName(d, start).$1,
          ),
        );
      case DnsRecord.typeSrv:
        records.add(
          DnsRecord(
            name: name,
            type: type,
            ttl: ttl,
            port: u16(start + 4),
            target: _readName(d, start + 6).$1,
          ),
        );
      case DnsRecord.typeTxt:
        final txt = <String, String>{};
        var o = start;
        while (o < start + length) {
          final n = d[o];
          final entry = utf8.decode(
            d.sublist(o + 1, o + 1 + n),
            allowMalformed: true,
          );
          final eq = entry.indexOf('=');
          if (eq > 0) txt[entry.substring(0, eq)] = entry.substring(eq + 1);
          o += 1 + n;
        }
        records.add(DnsRecord(name: name, type: type, ttl: ttl, txt: txt));
      case DnsRecord.typeA:
        records.add(
          DnsRecord(
            name: name,
            type: type,
            ttl: ttl,
            address: d.sublist(start, start + 4).join('.'),
          ),
        );
    }
  }
  return DnsPacket(
    isResponse: flags & 0x8000 != 0,
    questions: questions,
    records: records,
  );
}

/// Longest name (RFC 1035), length bytes included. Without it, thousands of
/// records pointing at one long name would turn a small packet into a huge job.
const _maxName = 255;

/// Reads a name, compression included; returns it with the offset that follows.
(String, int) _readName(Uint8List d, int start) {
  final labels = <String>[];
  var offset = start;
  int? after;
  var jumps = 0;
  var length = 1;
  while (true) {
    final len = d[offset];
    if (len == 0) {
      offset++;
      break;
    }
    if (len & 0xc0 == 0xc0) {
      after ??= offset + 2;
      offset = (len & 0x3f) << 8 | d[offset + 1];
      if (++jumps > 20) throw const FormatException('compression loop');
      continue;
    }
    length += 1 + len;
    if (length > _maxName) throw const FormatException('name too long');
    labels.add(
      utf8.decode(
        d.sublist(offset + 1, offset + 1 + len),
        allowMalformed: true,
      ),
    );
    offset += 1 + len;
  }
  return (labels.join('.'), after ?? offset);
}
