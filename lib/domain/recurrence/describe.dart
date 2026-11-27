import 'recurrence.dart';

/// Structured description of a recurrence, for the UI to phrase.
class RecurrenceDescription {
  const RecurrenceDescription({
    required this.preset,
    required this.interval,
    required this.end,
    required this.nextOccurrences,
    required this.last,
  });

  final RecurrencePreset preset;
  final Interval interval;
  final RecurrenceEnd end;
  final List<DateTime> nextOccurrences;
  final DateTime? last;
}

RecurrenceDescription describe(
  Recurrence r, {
  required DateTime today,
  int nextCount = 3,
}) {
  final next = <DateTime>[];
  for (var k = 0; next.length < nextCount; k++) {
    final date = r.occurrence(k);
    if (date == null) break;
    if (!date.isBefore(today)) next.add(date);
  }
  return RecurrenceDescription(
    preset: _presetOf(r),
    interval: r.interval,
    end: r.end,
    nextOccurrences: next,
    last: r.last,
  );
}

RecurrencePreset _presetOf(Recurrence r) {
  if (r.occurrence(0) != null && r.occurrence(1) == null) {
    return RecurrencePreset.once;
  }
  final i = r.interval;
  const known = [
    RecurrencePreset.weekly,
    RecurrencePreset.biweekly,
    RecurrencePreset.monthly,
    RecurrencePreset.quarterly,
    RecurrencePreset.semiannual,
    RecurrencePreset.yearly,
  ];
  for (final p in known) {
    if (p.interval == i) return p;
  }
  return RecurrencePreset.custom(i.n, i.unit);
}
