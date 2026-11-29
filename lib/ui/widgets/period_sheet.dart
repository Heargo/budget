import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/dashboard/shown_period.dart';
import '../../application/providers.dart';
import '../../domain/dashboard/period.dart';
import '../../domain/money.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';
import 'segmented_toggle.dart';

const _units = PeriodUnit.values;

/// Asks for a day, week, month or year; null when dismissed. "Back to today"
/// answers the current month.
Future<Period?> pickPeriod(BuildContext context, WidgetRef ref, Period shown) {
  final today = Period.containing(
    PeriodUnit.month,
    ref.read(clockProvider).now(),
  );
  return showModalBottomSheet<Period>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (_) => PeriodSheet(shown: shown, today: today),
  );
}

class PeriodSheet extends ConsumerStatefulWidget {
  const PeriodSheet({super.key, required this.shown, required this.today});

  final Period shown;

  /// What "back to today" selects.
  final Period today;

  @override
  ConsumerState<PeriodSheet> createState() => _PeriodSheetState();
}

class _PeriodSheetState extends ConsumerState<PeriodSheet> {
  late PeriodUnit _unit = widget.shown.unit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final entries =
        ref.watch(selectablePeriodEntriesProvider(_unit)).value ??
        const <PeriodEntry>[];
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: p.handle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Text(
              l10n.periodSheetTitle,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SegmentedToggle(
              labels: [
                l10n.periodUnitDay,
                l10n.periodUnitWeek,
                l10n.periodUnitMonth,
                l10n.periodUnitYear,
              ],
              keys: [for (final u in _units) Key('period.unit.${u.name}')],
              selected: _units.indexOf(_unit),
              onSelect: (i) => setState(() => _unit = _units[i]),
            ),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListView(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  children: [
                    for (var i = 0; i < entries.length; i++)
                      _PeriodRow(
                        entry: entries[i],
                        locale: locale,
                        selected: entries[i].period == widget.shown,
                        last: i == entries.length - 1,
                        sub: entries[i].period == widget.today
                            ? l10n.periodCurrentSub
                            : l10n.periodPastSub,
                        onTap: () =>
                            Navigator.of(context).pop(entries[i].period),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: OutlinedButton(
              key: const Key('period.today'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                maximumSize: const Size.fromHeight(48),
                foregroundColor: p.ink,
                side: BorderSide(color: p.outline),
                shape: const StadiumBorder(),
                textStyle: const TextStyle(fontWeight: FontWeight.w600),
              ),
              onPressed: () => Navigator.of(context).pop(widget.today),
              child: Text(l10n.periodBackToToday),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            child: Text(
              l10n.periodNote,
              style: TextStyle(fontSize: 11, color: p.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodRow extends StatelessWidget {
  const _PeriodRow({
    required this.entry,
    required this.locale,
    required this.selected,
    required this.last,
    required this.sub,
    required this.onTap,
  });

  final PeriodEntry entry;
  final String locale;
  final bool selected;
  final bool last;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final start = DateFormat('yyyy-MM-dd').format(entry.period.start);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        key: Key('period.item.$start'),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            border: last ? null : Border(bottom: BorderSide(color: p.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.period.label(locale),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      sub,
                      style: TextStyle(fontSize: 10, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Text(
                Money(entry.spent).formatRounded(locale),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? p.ink : p.card,
                  border: selected
                      ? null
                      : Border.all(color: p.outline, width: 2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pill that shows the period and opens the sheet. Keeps the
/// `Key('home.month')` of the month picker it replaces.
class PeriodButton extends StatelessWidget {
  const PeriodButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: const Key('home.month'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_month_rounded, size: 20, color: p.ink),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: p.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
