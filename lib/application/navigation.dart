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

enum StatsTab { evolution, categories, savings, season, trend }

/// The statistics sub-tab currently shown.
final statsTabProvider = NotifierProvider<StatsTabNotifier, StatsTab>(
  StatsTabNotifier.new,
);

class StatsTabNotifier extends Notifier<StatsTab> {
  @override
  StatsTab build() => StatsTab.evolution;

  void select(StatsTab tab) => state = tab;
}
