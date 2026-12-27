import 'dart:async';

import 'package:android_file_picker/android_file_picker.dart';
import 'package:budget/data/files/system_file_gateway.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// On Android the picker copies the chosen file in the cache of the app and
// leaves it there: a private key in clear would stay on disk.

final class _File extends PlatformFile {
  _File(this._read);

  final Future<Uint8List> Function() _read;

  @override
  String get name => 'key.pem';

  @override
  Future<Uint8List> readAsBytes() => _read();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Picker extends FilePickerPlatform {
  _Picker(
    this.calls,
    Future<Uint8List> Function() read, {
    this.clearFails = false,
  }) : _file = _File(() {
         calls.add('read');
         return read();
       });

  final List<String> calls;
  final bool clearFails;
  final PlatformFile _file;

  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    dynamic Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _file;

  @override
  Future<void> clearTemporaryFiles() async {
    calls.add('clear');
    if (clearFails) throw StateError('cache');
  }
}

void main() {
  // Android may kill the app while the picker is open: the plugin then copies
  // the chosen file at the next launch, and nothing reads it.
  group('a pick lost with the app', () {
    const channel = MethodChannel('miguelruivo.flutter.plugins.filepicker');

    void answer(Future<Object?> Function(MethodCall call) handler) {
      final messenger =
          TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, handler);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      FilePickerPlatform.instance = FilePickerAndroid();
    }

    test('its copy is erased once finished', () async {
      final calls = <String>[];
      final copied = Completer<void>();
      answer((call) async {
        calls.add(call.method);
        if (call.method == 'retrieveLostData') await copied.future;
        return null;
      });

      final erased = const SystemFileGateway().eraseLostCopies();
      await pumpEventQueue();
      expect(calls, ['retrieveLostData']);

      copied.complete();
      await erased;
      expect(calls, ['retrieveLostData', 'clear']);
    });

    test('its copy is erased even when it cannot be retrieved', () async {
      final calls = <String>[];
      answer((call) async {
        calls.add(call.method);
        if (call.method == 'retrieveLostData') {
          throw PlatformException(code: 'lost');
        }
        return null;
      });

      await const SystemFileGateway().eraseLostCopies();
      expect(calls, ['retrieveLostData', 'clear']);
    });

    test('a new pick waits for the erasure, which would take it', () async {
      final calls = <String>[];
      final copied = Completer<void>();
      answer((call) async {
        calls.add(call.method);
        if (call.method == 'retrieveLostData') await copied.future;
        return null;
      });

      final erased = const SystemFileGateway().eraseLostCopies();
      final picked = const SystemFileGateway().pickFile(extensions: ['pem']);
      await pumpEventQueue();
      expect(calls, ['retrieveLostData']);

      copied.complete();
      await erased;
      await picked;
      expect(calls.take(2), ['retrieveLostData', 'clear']);
      expect(calls, hasLength(4));
      expect(calls.last, 'clear');
    });
  });

  test('the copy made by the picker is erased once read', () async {
    final calls = <String>[];
    FilePickerPlatform.instance = _Picker(
      calls,
      () async => Uint8List.fromList([1, 2, 3]),
    );

    final file = await const SystemFileGateway().pickFile(extensions: ['pem']);

    expect(file!.name, 'key.pem');
    expect(file.bytes, [1, 2, 3]);
    expect(calls, ['read', 'clear']);
  });

  test('and even when it cannot be read', () async {
    final calls = <String>[];
    FilePickerPlatform.instance = _Picker(
      calls,
      () async => throw const FormatException('unreadable'),
    );

    await expectLater(
      const SystemFileGateway().pickFile(extensions: ['pem']),
      throwsFormatException,
    );
    expect(calls, ['read', 'clear']);
  });

  test('a failed clean-up does not lose the file', () async {
    final calls = <String>[];
    FilePickerPlatform.instance = _Picker(
      calls,
      () async => Uint8List.fromList([1, 2, 3]),
      clearFails: true,
    );

    final file = await const SystemFileGateway().pickFile(extensions: ['pem']);

    expect(file!.bytes, [1, 2, 3]);
    expect(calls, ['read', 'clear']);
  });
}
