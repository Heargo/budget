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

/// Whether the Associations screen replaces Synchro inside the Synchro tab.
final associationsOpenProvider =
    NotifierProvider<AssociationsOpenNotifier, bool>(
      AssociationsOpenNotifier.new,
    );

class AssociationsOpenNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;
  void close() => state = false;
}

/// The shared joint account screen, shown over the current tab; null when
/// closed. [accountId] is the account to share, when one was chosen.
final jointOpenProvider =
    NotifierProvider<JointOpenNotifier, ({String? accountId})?>(
      JointOpenNotifier.new,
    );

class JointOpenNotifier extends Notifier<({String? accountId})?> {
  @override
  ({String? accountId})? build() => null;

  void open([String? accountId]) => state = (accountId: accountId);
  void close() => state = null;
}

enum StatsTab { evolution, categories, people, savings, season, trend }

/// The statistics sub-tab currently shown.
final statsTabProvider = NotifierProvider<StatsTabNotifier, StatsTab>(
  StatsTabNotifier.new,
);

class StatsTabNotifier extends Notifier<StatsTab> {
  @override
  StatsTab build() => StatsTab.evolution;

  void select(StatsTab tab) => state = tab;
}
