import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Interval;

import '../../../domain/recurrence/recurrence.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import 'repeat_summary_logic.dart';

/// Opens the repeat sheet; resolves to the chosen recurrence (starting
/// [today]), or null when dismissed.
Future<Recurrence?> showRepeatSheet(
  BuildContext context, {
  required DateTime today,
  required Recurrence initial,
}) => showModalBottomSheet<Recurrence>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _RepeatSheet(today: today, initial: initial),
);

enum _Choice {
  once,
  weekly,
  biweekly,
  monthly,
  quarterly,
  semiannual,
  yearly,
  custom,
}

enum _EndMode { never, until, count }

const _presets = {
  _Choice.weekly: RecurrencePreset.weekly,
  _Choice.biweekly: RecurrencePreset.biweekly,
  _Choice.monthly: RecurrencePreset.monthly,
  _Choice.quarterly: RecurrencePreset.quarterly,
  _Choice.semiannual: RecurrencePreset.semiannual,
  _Choice.yearly: RecurrencePreset.yearly,
};

class _RepeatSheet extends StatefulWidget {
  const _RepeatSheet({required this.today, required this.initial});

  final DateTime today;
  final Recurrence initial;

  @override
  State<_RepeatSheet> createState() => _RepeatSheetState();
}

class _RepeatSheetState extends State<_RepeatSheet> {
  _Choice _choice = _Choice.once;
  int _n = 10;
  IntervalUnit _unit = IntervalUnit.day;
  _EndMode _endMode = _EndMode.never;
  late DateTime _until = addMonths(widget.today, 12);
  int _count = 12;

  @override
  void initState() {
    super.initState();
    final r = widget.initial;
    if (r.occurrence(1) == null) return;
    final match = _presets.entries.where((e) => e.value.interval == r.interval);
    if (match.isNotEmpty) {
      _choice = match.first.key;
    } else {
      _choice = _Choice.custom;
      _n = r.interval.n;
      _unit = r.interval.unit;
    }
    final end = r.end;
    switch (end) {
      case NeverEnd():
        break;
      case UntilEnd():
        _endMode = _EndMode.until;
        _until = end.date;
      case CountEnd():
        _endMode = _EndMode.count;
        _count = end.n;
    }
  }

  Recurrence get _recurrence {
    if (_choice == _Choice.once) {
      return RecurrencePreset.once.toRecurrence(start: widget.today);
    }
    final interval = _choice == _Choice.custom
        ? Interval(_n, _unit)
        : _presets[_choice]!.interval!;
    final end = switch (_endMode) {
      _EndMode.never => const RecurrenceEnd.never(),
      _EndMode.until => RecurrenceEnd.until(_until),
      _EndMode.count => RecurrenceEnd.count(_count),
    };
    return Recurrence(start: widget.today, interval: interval, end: end);
  }

  String _choiceLabel(AppLocalizations l10n, _Choice c) => switch (c) {
    _Choice.once => l10n.repeatOnce,
    _Choice.weekly => l10n.repeatWeekly,
    _Choice.biweekly => l10n.repeatBiweekly,
    _Choice.monthly => l10n.repeatMonthly,
    _Choice.quarterly => l10n.repeatQuarterly,
    _Choice.semiannual => l10n.repeatSemiannual,
    _Choice.yearly => l10n.repeatYearly,
    _Choice.custom => l10n.repeatCustomChoice,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final r = _recurrence;
    final repeating = _choice != _Choice.once;
    return BottomSheetScaffold(
      title: l10n.optionRepeat,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ChoiceGrid(
                    labels: [
                      for (final c in _Choice.values) _choiceLabel(l10n, c),
                    ],
                    selected: _choice.index,
                    onSelect: (i) =>
                        setState(() => _choice = _Choice.values[i]),
                  ),
                  if (_choice == _Choice.custom) ...[
                    const SizedBox(height: 12),
                    _EveryBlock(
                      n: _n,
                      unit: _unit,
                      onN: (n) => setState(() => _n = n),
                      onUnit: (u) => setState(() => _unit = u),
                    ),
                  ],
                  if (repeating) ...[
                    const SizedBox(height: 12),
                    _EndBlock(
                      mode: _endMode,
                      until: _until,
                      count: _count,
                      today: widget.today,
                      locale: locale,
                      onMode: (m) => setState(() => _endMode = m),
                      onUntil: (d) => setState(() => _until = d),
                      onCount: (n) => setState(() => _count = n),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.soft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            repeatSummary(
                              r,
                              today: widget.today,
                              l10n: l10n,
                              locale: locale,
                            ),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            nextDatesLine(
                              r,
                              today: widget.today,
                              l10n: l10n,
                              locale: locale,
                            ),
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              key: const Key('repeat.validate'),
              onPressed: () => Navigator.of(context).pop(r),
              child: Text(
                l10n.validateButton,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChoiceGrid extends StatelessWidget {
  const _ChoiceGrid({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < labels.length; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: Container(
                  width: width,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? p.ink : p.card,
                    borderRadius: BorderRadius.circular(21),
                  ),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: i == selected ? p.card : p.ink,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: p.card, shape: BoxShape.circle),
            child: Icon(icon, color: p.ink, size: 20),
          ),
        ),
      ),
    );
  }
}

class _MiniSegment extends StatelessWidget {
  const _MiniSegment({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? p.ink : null,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: i == selected ? p.card : p.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.minusTooltip,
    required this.plusTooltip,
    required this.onMinus,
    required this.onPlus,
  });

  final String value;
  final String minusTooltip;
  final String plusTooltip;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundButton(
          icon: Icons.remove_rounded,
          tooltip: minusTooltip,
          onTap: onMinus,
        ),
        Container(
          constraints: const BoxConstraints(minWidth: 40),
          alignment: Alignment.center,
          child: Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
        ),
        _RoundButton(
          icon: Icons.add_rounded,
          tooltip: plusTooltip,
          onTap: onPlus,
        ),
      ],
    );
  }
}

class _EveryBlock extends StatelessWidget {
  const _EveryBlock({
    required this.n,
    required this.unit,
    required this.onN,
    required this.onUnit,
  });

  final int n;
  final IntervalUnit unit;
  final ValueChanged<int> onN;
  final ValueChanged<IntervalUnit> onUnit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.repeatEveryLabel,
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
              ),
              _Stepper(
                value: '$n',
                minusTooltip: l10n.repeatMinusTooltip,
                plusTooltip: l10n.repeatPlusTooltip,
                onMinus: () => onN(n > 1 ? n - 1 : 1),
                onPlus: () => onN(n + 1),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _MiniSegment(
            labels: [l10n.unitDays, l10n.unitWeeks, l10n.unitMonths],
            selected: unit.index,
            onSelect: (i) => onUnit(IntervalUnit.values[i]),
          ),
        ],
      ),
    );
  }
}

class _EndBlock extends StatelessWidget {
  const _EndBlock({
    required this.mode,
    required this.until,
    required this.count,
    required this.today,
    required this.locale,
    required this.onMode,
    required this.onUntil,
    required this.onCount,
  });

  final _EndMode mode;
  final DateTime until;
  final int count;
  final DateTime today;
  final String locale;
  final ValueChanged<_EndMode> onMode;
  final ValueChanged<DateTime> onUntil;
  final ValueChanged<int> onCount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.repeatEndLabel,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 8),
        _MiniSegment(
          labels: [
            l10n.repeatEndNever,
            l10n.repeatEndOnDate,
            l10n.repeatEndAfterCount,
          ],
          selected: mode.index,
          onSelect: (i) => onMode(_EndMode.values[i]),
        ),
        if (mode != _EndMode.never) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  mode == _EndMode.until
                      ? DateFormat.yMMMd(locale).format(until)
                      : '$count',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
              if (mode == _EndMode.until)
                _Stepper(
                  value: '',
                  minusTooltip: l10n.repeatMonthEarlierTooltip,
                  plusTooltip: l10n.repeatMonthLaterTooltip,
                  onMinus: () {
                    final d = addMonths(until, -1);
                    onUntil(d.isBefore(today) ? today : d);
                  },
                  onPlus: () => onUntil(addMonths(until, 1)),
                )
              else
                _Stepper(
                  value: '',
                  minusTooltip: l10n.repeatFewerTooltip,
                  plusTooltip: l10n.repeatMoreTooltip,
                  onMinus: () => onCount(count > 1 ? count - 1 : 1),
                  onPlus: () => onCount(count + 1),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
