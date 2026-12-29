import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'frame_reader.dart';
import 'link_exception.dart';

/// A message is the length of its body on a line, then the body: gzipped JSON.
/// [maxBytes] bounds both the body received and what it inflates to, so that
/// nothing longer is ever held in memory.
void writeMessage(Socket socket, Map<String, Object?> message) {
  final body = gzip.encode(utf8.encode(jsonEncode(message)));
  socket
    ..write('${body.length}\n')
    ..add(body);
}

Future<Map<String, Object?>> readMessage(
  FrameReader reader, {
  required int maxBytes,
  required Duration headerTimeout,
  required Duration bodyTimeout,
}) async {
  final length = int.tryParse(
    await reader.readLine(timeout: headerTimeout) ?? '',
  );
  if (length == null || length < 0 || length > maxBytes) {
    throw const LinkException('message refused');
  }
  final output = _BoundedSink(maxBytes);
  final input = gzip.decoder.startChunkedConversion(output);
  await reader
      .take(length)
      .forEach(input.add)
      .timeout(
        bodyTimeout,
        onTimeout: () => throw const LinkException('timed out'),
      );
  input.close();
  final json = jsonDecode(utf8.decode(output.bytes.takeBytes()));
  return Map<String, Object?>.from(json as Map);
}

class _BoundedSink implements Sink<List<int>> {
  _BoundedSink(this.maxBytes);

  final int maxBytes;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> data) {
    if (bytes.length + data.length > maxBytes) {
      throw const LinkException('message too long');
    }
    bytes.add(data);
  }

  @override
  void close() {}
}
