import '../forecast/account_filter.dart';
import '../model/scheduled_payment.dart';

/// Number of active scheduled payments of [filter]'s account(s) whose next
/// due date is after [today].
int upcomingOperationsCount({
  required List<ScheduledPayment> payments,
  required AccountFilter filter,
  required DateTime today,
}) => payments.where((p) {
  final due = p.nextDue;
  return p.active &&
      due != null &&
      due.isAfter(today) &&
      filter.matches(p.accountId);
}).length;
