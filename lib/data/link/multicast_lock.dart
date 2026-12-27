import 'dart:io';

import 'package:flutter/services.dart';

/// Wi-Fi multicast lock: without it Android filters out the mDNS packets.
abstract interface class MulticastLock {
  Future<void> acquire();

  Future<void> release();
}

/// `WifiManager.MulticastLock` through the Kotlin platform channel
/// (`SharingChannel`); nothing to do outside Android.
class AndroidMulticastLock implements MulticastLock {
  const AndroidMulticastLock();

  static const _channel = MethodChannel('dev.budget/multicast_lock');

  @override
  Future<void> acquire() => _call('acquire');

  @override
  Future<void> release() => _call('release');

  Future<void> _call(String method) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>(method);
    } on PlatformException {
      // No lock: discovery may miss the other phone, the next start retries.
    } on MissingPluginException {
      // Same.
    }
  }
}
