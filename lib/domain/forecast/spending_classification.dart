import '../model/scheduled_payment.dart';
import '../model/transaction.dart';
import 'annual_habits.dart';
import 'scheduled_match.dart';

/// The one component of the forecast a past expense belongs to.
enum SpendingClass { scheduled, habit, variable }

/// Classifies each past expense of [history] (keyed by transaction id) in
/// exactly one class: an occurrence of a [scheduled] payment, an operation of
/// an enabled annual habit, or variable spending. Habits whose key is in
/// [disabledHabits] fall back to variable. Income, transfers and operations
/// after [today] are left out.
Map<String, SpendingClass> classifySpending(
  List<Transaction> history,
  List<ScheduledPayment> scheduled,
  Set<String> disabledHabits,
  DateTime today,
) {
  final day = DateTime(today.year, today.month, today.day);
  final habitIds = <String>{
    for (final h in detectAnnualHabits(history, today, scheduled: scheduled))
      if (!disabledHabits.contains(h.key)) ...h.transactionIds,
  };
  final result = <String, SpendingClass>{};
  for (final t in history) {
    if (t.transferId != null || t.amount.cents >= 0) continue;
    if (DateTime(t.date.year, t.date.month, t.date.day).isAfter(day)) continue;
    result[t.id] = isScheduledOccurrence(t, scheduled)
        ? SpendingClass.scheduled
        : habitIds.contains(t.id)
        ? SpendingClass.habit
        : SpendingClass.variable;
  }
  return result;
}
