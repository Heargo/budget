import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/model/account.dart';
import '../domain/stats/savings.dart';
import 'entry.dart';
import 'providers.dart';

/// The choices of the statistics "Savings" tab: mode, unit and the selected
/// bar ([selected] null = the current period).
class SavingsView {
  const SavingsView({
    this.mode = SavingsMode.all,
    this.unit = SavingsUnit.month,
    this.selected,
  });

  final SavingsMode mode;
  final SavingsUnit unit;
  final int? selected;
}

final savingsViewProvider = NotifierProvider<SavingsViewNotifier, SavingsView>(
  SavingsViewNotifier.new,
);

class SavingsViewNotifier extends Notifier<SavingsView> {
  @override
  SavingsView build() => const SavingsView();

  void setMode(SavingsMode mode) =>
      state = SavingsView(mode: mode, unit: state.unit);

  void setUnit(SavingsUnit unit) =>
      state = SavingsView(mode: state.mode, unit: unit);

  void select(int index) =>
      state = SavingsView(mode: state.mode, unit: state.unit, selected: index);
}

/// What the "Savings" tab shows for the chosen mode and unit.
class SavingsData {
  const SavingsData({
    required this.periods,
    required this.totals,
    required this.savingsNames,
    required this.today,
  });

  final List<SavingsPeriod> periods;
  final SavingsTotals totals;

  /// Names of the accounts of type Savings.
  final List<String> savingsNames;

  bool get hasSavingsAccount => savingsNames.isNotEmpty;
  final DateTime today;
}

/// Null while the accounts or the transactions load.
final savingsDataProvider = Provider.autoDispose<SavingsData?>((ref) {
  final view = ref.watch(savingsViewProvider);
  final now = ref.watch(clockProvider).now();
  final today = DateTime(now.year, now.month, now.day);
  final transactions = ref.watch(transactionsProvider).value;
  final accounts = ref.watch(accountsProvider).value;
  if (transactions == null || accounts == null) return null;
  final periods = savingsByPeriod(
    transactions,
    accounts,
    view.mode,
    view.unit,
    today,
  );
  return SavingsData(
    periods: periods,
    totals: savingsTotals(periods),
    savingsNames: [
      for (final a in accounts)
        if (a.kind == AccountKind.savings) a.name,
    ],
    today: today,
  );
});
