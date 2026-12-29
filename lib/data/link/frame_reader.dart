import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'link_exception.dart';

/// Reads a socket: capped control lines, then a given number of bytes.
class FrameReader {
  FrameReader(Stream<List<int>> source) : _iterator = StreamIterator(source);

  /// Longest control line accepted.
  static const maxLineBytes = 64 * 1024;

  final StreamIterator<List<int>> _iterator;
  List<int> _chunk = const [];
  var _position = 0;

  Future<bool> _fill() async {
    if (!await _iterator.moveNext()) return false;
    _chunk = _iterator.current;
    _position = 0;
    return true;
  }

  /// Next line, or null when the connection closes first.
  /// Throws [LinkException] when it exceeds [maxLineBytes] or after [timeout].
  Future<String?> readLine({Duration? timeout}) {
    final result = _readLine();
    if (timeout == null) return result;
    return result.timeout(
      timeout,
      onTimeout: () => throw const LinkException('timed out'),
    );
  }

  Future<String?> _readLine() async {
    final line = BytesBuilder(copy: false);
    while (true) {
      if (_position >= _chunk.length && !await _fill()) return null;
      final end = _chunk.indexOf(10, _position);
      final stop = end < 0 ? _chunk.length : end;
      line.add(Uint8List.fromList(_chunk.sublist(_position, stop)));
      _position = end < 0 ? stop : end + 1;
      if (line.length > maxLineBytes) {
        throw const LinkException('line too long');
      }
      if (end >= 0) return utf8.decode(line.takeBytes());
    }
  }

  /// Exactly [count] bytes, in chunks.
  Stream<List<int>> take(int count) async* {
    var left = count;
    while (left > 0) {
      if (_position >= _chunk.length && !await _fill()) {
        throw const LinkException('stream cut');
      }
      final n = _chunk.length - _position < left
          ? _chunk.length - _position
          : left;
      yield _chunk.sublist(_position, _position + n);
      _position += n;
      left -= n;
    }
  }
}
