import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/log_entry.dart';
import 'app_log.dart';
import 'providers.dart';
import 'scheduled.dart';
import 'sharing.dart';

/// Close changes make one sync.
const sharingSyncDelay = Duration(seconds: 1);

/// Syncs the shared account by itself (ADR 0005: only with the app open): at
/// launch, when it comes back to the foreground and after a change. Without a
/// share nothing is opened. A failure never reaches the app.
class SharingAuto {
  SharingAuto(this._ref);

  final Ref _ref;
  StreamSubscription<void>? _changes;
  Timer? _delay;
  var _paused = false;
  var _disposed = false;

  Sharing get _sharing => _ref.read(sharingProvider);

  Future<void> start() async {
    _changes = _ref.read(sharingRepositoryProvider).changes.listen((_) {
      if (_paused) return;
      _delay?.cancel();
      _delay = Timer(sharingSyncDelay, () => _guard(_sendChanges));
    });
    await _guard(() async {
      await _ref.read(launchMaterializationProvider.future);
      if (_disposed) return;
      if (await _sharing.isShared()) {
        await _sync();
      } else if (!_sharing.isPairing &&
          await _ref.read(sharingRepositoryProvider).read() != null) {
        // An association the app was closed in the middle of.
        await _sharing.cancel();
      }
    });
  }

  /// Stops listening. During an association nothing is closed: the scanner or
  /// a system sheet pauses the app too.
  Future<void> pause() async {
    _paused = true;
    _delay?.cancel();
    await _guard(() async {
      if (await _sharing.isShared() && _paused) await _sharing.suspend();
    });
  }

  Future<void> resume() async {
    if (!_paused) return;
    _paused = false;
    await _guard(() async {
      if (await _sharing.isShared()) await _sync();
    });
  }

  void dispose() {
    _disposed = true;
    _delay?.cancel();
    _changes?.cancel();
  }

  Future<void> _sendChanges() async {
    if (!_paused && await _sharing.hasUnsent()) await _sync();
  }

  Future<void> _sync() async {
    if (_paused || _disposed) return;
    await _sharing.resume();
    await _sharing.synchronize();
    // Paused during the exchange: the sync may have opened the link again.
    if (_paused) await _sharing.suspend();
  }

  Future<void> _guard(Future<void> Function() action) async {
    if (_disposed) return;
    try {
      await action();
    } on Object catch (e) {
      if (_disposed) return;
      await _ref
          .read(appLogProvider)
          .warning(
            LogCategory.sync,
            'Sharing sync not run: ${describeError(e)}',
          );
    }
  }
}

final sharingAutoProvider = Provider<SharingAuto>((ref) {
  final auto = SharingAuto(ref);
  ref.onDispose(auto.dispose);
  return auto;
});
