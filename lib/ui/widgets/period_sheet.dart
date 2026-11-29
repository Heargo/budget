import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../application/dashboard/shown_period.dart';
import '../../application/providers.dart';
import '../../domain/dashboard/period.dart';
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
    final periods =
        ref.watch(selectablePeriodsProvider(_unit)).value ?? const <Period>[];
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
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
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final period in periods)
                  ListTile(
                    key: Key(
                      'period.item.${DateFormat('yyyy-MM-dd').format(period.start)}',
                    ),
                    minTileHeight: 48,
                    title: Text(period.label(locale)),
                    selected: period == widget.shown,
                    selectedColor: p.ink,
                    trailing: period == widget.shown
                        ? const Icon(Icons.check_rounded)
                        : null,
                    onTap: () => Navigator.of(context).pop(period),
                  ),
              ],
            ),
          ),
          TextButton(
            key: const Key('period.today'),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: () => Navigator.of(context).pop(widget.today),
            child: Text(l10n.periodBackToToday),
          ),
        ],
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
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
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
