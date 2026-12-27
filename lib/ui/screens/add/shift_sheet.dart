import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Interval;

import '../../../domain/model/scheduled_payment.dart';
import '../../../domain/recurrence/recurrence.dart';
import '../../../domain/recurrence/shift.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/shown_label.dart';

/// The choice made in the shift sheet.
typedef ShiftChoice = ({ShiftScope scope, DateTime to});

/// Opens the "Prochaine échéance" sheet for [payment]; resolves to the chosen
/// scope and date, or null when dismissed.
Future<ShiftChoice?> showShiftSheet(
  BuildContext context, {
  required ScheduledPayment payment,
  required DateTime today,
  required ShiftScope scope,
  required DateTime selected,
}) => showModalBottomSheet<ShiftChoice>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _ShiftSheet(
    payment: payment,
    today: today,
    scope: scope,
    selected: selected,
  ),
);

class _ShiftSheet extends StatefulWidget {
  const _ShiftSheet({
    required this.payment,
    required this.today,
    required this.scope,
    required this.selected,
  });

  final ScheduledPayment payment;
  final DateTime today;
  final ShiftScope scope;
  final DateTime selected;

  @override
  State<_ShiftSheet> createState() => _ShiftSheetState();
}

class _ShiftSheetState extends State<_ShiftSheet> {
  late ShiftScope _scope = widget.scope;
  late DateTime _selected = widget.selected;

  ScheduledPayment get _p => widget.payment;
  bool get _oneOff => _p.recurrence.occurrence(1) == null;
  DateTime get _original =>
      _p.shift?.from ?? _p.originalNextDue ?? _p.recurrence.start;
  DateTime get _first => shiftEarliest(widget.today);
  DateTime get _last =>
      shiftLatestFor(_p, _scope, widget.today) ?? shiftLatest(widget.today);

  DateTime _clamp(DateTime d) {
    if (d.isBefore(_first)) return _first;
    if (d.isAfter(_last)) return _last;
    return d;
  }

  void _setScope(ShiftScope scope) => setState(() {
    _scope = scope;
    _selected = _clamp(_selected);
  });

  List<String> _effect(AppLocalizations l10n, String locale) {
    final fmt = DateFormat.MMMd(locale);
    final unchanged =
        _selected == _p.nextDue ||
        (!_oneOff && _scope == ShiftScope.one && _selected == _original);
    if (unchanged) {
      return [l10n.shiftEffectUnchanged(fmt.format(_selected))];
    }
    if (_oneOff) return [l10n.shiftEffectOnce(fmt.format(_selected))];
    final monthly =
        _p.recurrence.interval.unit == IntervalUnit.month &&
        _p.recurrence.interval.n == 1;
    if (_scope == ShiftScope.one) {
      return [
        l10n.shiftEffectOne(fmt.format(_original), fmt.format(_selected)),
        if (monthly)
          l10n.shiftEffectOneNoteMonthly(_original.day)
        else
          l10n.shiftEffectOneNote,
      ];
    }
    return [
      monthly
          ? l10n.shiftEffectSeriesMonthly(fmt.format(_selected), _selected.day)
          : l10n.shiftEffectSeries(fmt.format(_selected)),
      l10n.shiftEffectSeriesNote,
      if (monthly && _selected.day > 28) l10n.shiftEffectLastDay,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final effect = _effect(l10n, locale);
    return KeyedSubtree(
      key: const Key('shiftSheet'),
      child: BottomSheetScaffold(
        title: l10n.shiftSheetTitle,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.shiftSheetDue(
                        shownLabel(l10n, _p.label),
                        DateFormat.MMMd(locale).format(_original),
                      ),
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    if (!_oneOff) ...[
                      Container(
                        height: 44,
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: p.soft,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          children: [
                            _ScopeButton(
                              key: const Key('shiftSheet.scope.one'),
                              label: l10n.shiftScopeOne,
                              selected: _scope == ShiftScope.one,
                              onTap: () => _setScope(ShiftScope.one),
                            ),
                            _ScopeButton(
                              key: const Key('shiftSheet.scope.series'),
                              label: l10n.shiftScopeSeries,
                              selected: _scope == ShiftScope.series,
                              onTap: () => _setScope(ShiftScope.series),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    CalendarDatePicker(
                      key: ValueKey(_scope),
                      initialDate: _selected,
                      firstDate: _first,
                      lastDate: _last,
                      onDateChanged: (d) => setState(
                        () => _selected = DateTime(d.year, d.month, d.day),
                      ),
                    ),
                    Container(
                      key: const Key('shiftSheet.effect'),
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
                            effect.first,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: p.ink,
                            ),
                          ),
                          for (final line in effect.skip(1)) ...[
                            const SizedBox(height: 4),
                            Text(
                              line,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                key: const Key('shiftSheet.ok'),
                onPressed: () =>
                    Navigator.of(context)
                        .pop<ShiftChoice>((scope: _scope, to: _selected)),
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
      ),
    );
  }
}

class _ScopeButton extends StatelessWidget {
  const _ScopeButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? p.ink : null,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? p.card : p.ink,
            ),
          ),
        ),
      ),
    );
  }
}
