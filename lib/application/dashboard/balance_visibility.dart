import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the home balance tile shows the amount. In memory only: hidden at
/// startup and again whenever the app goes to the background.
final balanceShownProvider = NotifierProvider<BalanceShownNotifier, bool>(
  BalanceShownNotifier.new,
);

class BalanceShownNotifier extends Notifier<bool> {
  @override
  bool build() {
    final observer = _BackgroundObserver(() => state = false);
    WidgetsBinding.instance.addObserver(observer);
    ref.onDispose(() => WidgetsBinding.instance.removeObserver(observer));
    return false;
  }

  void toggle() => state = !state;
}

class _BackgroundObserver with WidgetsBindingObserver {
  _BackgroundObserver(this._onPaused);

  final void Function() _onPaused;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _onPaused();
  }
}
