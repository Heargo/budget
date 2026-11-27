import 'package:flutter_riverpod/flutter_riverpod.dart';

enum MainTab { home, stats, accounts, sync }

/// The tab of the bottom navigation bar currently shown.
final mainTabProvider = NotifierProvider<MainTabNotifier, MainTab>(
  MainTabNotifier.new,
);

class MainTabNotifier extends Notifier<MainTab> {
  @override
  MainTab build() => MainTab.home;

  void select(MainTab tab) => state = tab;
}

/// The statistics sub-tab: 0 Evolution, 1 Categories.
final statsTabProvider = NotifierProvider<StatsTabNotifier, int>(
  StatsTabNotifier.new,
);

class StatsTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}
