import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';

import '../../domain/sharing/phone_link.dart';

/// [QrScanner] on Google Code Scanner (no camera permission), through the
/// Kotlin platform channel (`SharingChannel`).
class AndroidQrScanner implements QrScanner {
  const AndroidQrScanner();

  static const _channel = MethodChannel('dev.budget/qr_scanner');

  @override
  bool get supported => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<String?> scan() async {
    if (!supported) return null;
    try {
      return await _channel.invokeMethod<String>('scan');
    } on PlatformException {
      throw const QrScannerUnavailable();
    } on MissingPluginException {
      throw const QrScannerUnavailable();
    }
  }
}
