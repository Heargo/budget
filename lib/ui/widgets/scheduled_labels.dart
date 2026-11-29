import '../../domain/model/scheduled_payment.dart';
import '../../domain/recurrence/recurrence.dart';
import '../../l10n/app_localizations.dart';

/// "Prélèvement", "Revenu"… for a scheduled payment's [kind].
String scheduledKindLabel(AppLocalizations l10n, ScheduledPaymentKind kind) =>
    switch (kind) {
      ScheduledPaymentKind.bill => l10n.scheduledKindBill,
      ScheduledPaymentKind.income => l10n.scheduledKindIncome,
      ScheduledPaymentKind.transfer => l10n.scheduledKindTransfer,
      ScheduledPaymentKind.subscription => l10n.scheduledKindSubscription,
    };

/// "chaque mois", "chaque trimestre", "une fois"… for a recurrence [r].
String scheduledFrequencyLabel(AppLocalizations l10n, Recurrence r) {
  final i = r.interval;
  final end = r.end;
  if (end is CountEnd && end.n == 1) return l10n.scheduledFreqOnce;
  switch ((i.unit, i.n)) {
    case (IntervalUnit.day, 1):
      return l10n.scheduledFreqDaily;
    case (IntervalUnit.week, 1):
      return l10n.scheduledFreqWeekly;
    case (IntervalUnit.week, 2):
      return l10n.scheduledFreqBiweekly;
    case (IntervalUnit.month, 1):
      return l10n.scheduledFreqMonthly;
    case (IntervalUnit.month, 3):
      return l10n.scheduledFreqQuarterly;
    case (IntervalUnit.month, 6):
      return l10n.scheduledFreqSemiannual;
    case (IntervalUnit.month, 12):
      return l10n.scheduledFreqYearly;
  }
  final unit = switch (i.unit) {
    IntervalUnit.day => l10n.unitDays,
    IntervalUnit.week => l10n.unitWeeks,
    IntervalUnit.month => l10n.unitMonths,
  };
  return l10n.scheduledFreqEveryN(i.n, unit);
}
