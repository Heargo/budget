import '../model/account.dart';
import '../model/scheduled_payment.dart';
import '../money.dart';
import 'month_forecast.dart' show AnnualHabitOccurrence;

/// The projected balance at the end of [date].
class BalancePoint {
  const BalancePoint({required this.date, required this.balance});

  final DateTime date;
  final Money balance;
}

/// A dated movement of the forecast; [amount] is signed.
class BalanceEvent {
  const BalanceEvent({
    required this.date,
    required this.amount,
    this.label = '',
  });

  final DateTime date;
  final Money amount;

  /// What moves the balance (payment label, habit label); empty if unknown.
  final String label;
}

/// One point per day from today to today + [days], and the dated events
/// (scheduled payments, annual habits) that move the balance.
class BalanceForecast {
  const BalanceForecast({required this.points, required this.events});

  final List<BalancePoint> points;
  final List<BalanceEvent> events;
}

/// Projects [account]'s [balance] over [days] days: scheduled payments and
/// annual habits on their dates, plus, when [includeVariable], [dailyVariable]
/// per day scaled by the coefficient of that day's month.
BalanceForecast forecastBalance({
  required Account account,
  required Money balance,
  required DateTime today,
  required List<ScheduledPayment> scheduled,
  required List<AnnualHabitOccurrence> habits,
  required Money dailyVariable,
  required List<double> coefficients,
  required bool includeVariable,
  int days = 30,
}) {
  final start = DateTime(today.year, today.month, today.day);
  final from = DateTime(start.year, start.month, start.day + 1);
  final to = DateTime(start.year, start.month, start.day + days + 1);

  final events = <BalanceEvent>[];
  for (final p in scheduled) {
    if (!p.active) continue;
    final isTransfer = p.kind == ScheduledPaymentKind.transfer;
    final Money amount;
    if (p.accountId == account.id) {
      // A transfer without destination has its other account on the other
      // phone: its amount is already signed for this one.
      amount = isTransfer && p.toAccountId != null ? -p.amount.abs() : p.amount;
    } else if (isTransfer && p.toAccountId == account.id) {
      amount = p.amount.abs();
    } else {
      continue;
    }
    for (final o in p.dueBetween(from: from, to: to)) {
      events.add(BalanceEvent(date: o, amount: amount, label: p.label));
    }
  }
  for (final h in habits) {
    final d = DateTime(h.date.year, h.date.month, h.date.day);
    if (d.isBefore(from) || !d.isBefore(to)) continue;
    events.add(BalanceEvent(date: d, amount: -h.amount, label: h.label));
  }
  events.sort((a, b) => a.date.compareTo(b.date));

  final points = <BalancePoint>[];
  var current = balance;
  var next = 0;
  for (var i = 0; i <= days; i++) {
    final date = DateTime(start.year, start.month, start.day + i);
    if (i > 0) {
      if (includeVariable) {
        final coefficient = coefficients[date.month - 1];
        current -= Money((dailyVariable.cents * coefficient).round());
      }
      while (next < events.length && !events[next].date.isAfter(date)) {
        current += events[next].amount;
        next++;
      }
    }
    points.add(BalancePoint(date: date, balance: current));
  }
  return BalanceForecast(points: points, events: events);
}
