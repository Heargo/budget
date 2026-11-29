import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/entry.dart';
import '../../../application/forecast.dart';
import '../../../application/providers.dart';
import '../../../application/stats.dart';
import '../../../domain/forecast/annual_habits.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/chart_card.dart';
import '../../widgets/chart_legend.dart';
import '../../widgets/habit_actions.dart';

/// Seasonality of the spending: one bar per month and the yearly habits.
class SeasonTab extends ConsumerStatefulWidget {
  const SeasonTab({super.key});

  @override
  ConsumerState<SeasonTab> createState() => _SeasonTabState();
}

class _SeasonTabState extends ConsumerState<SeasonTab> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(accountFilterProvider);
    final season = ref.watch(seasonProvider(filter)).value;
    if (season == null) return const SizedBox.shrink();
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final accountNames = {for (final a in accounts) a.id: a.shortName};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartCard(
          color: context.palette.a2,
          title: l10n.statsSeasonTitle(
            season.firstYear == season.lastYear
                ? '${season.lastYear}'
                : '${season.firstYear} → ${season.lastYear}',
          ),
          child: season.hasHistory
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    _Bars(season: season),
                    const SizedBox(height: 12),
                    ChartLegend(
                      items: [
                        ChartLegendItem(
                          marker: ChartLegendMarker.square,
                          label: l10n.statsSeasonForecastMonths,
                          color: context.palette.ink,
                        ),
                        ChartLegendItem(
                          marker: ChartLegendMarker.square,
                          label: l10n.statsSeasonOtherMonths,
                          color: context.palette.ink.withValues(alpha: 0.28),
                        ),
                        ChartLegendItem(
                          marker: ChartLegendMarker.dashed,
                          label: l10n.statsSeasonAverageMonth(
                            NumberFormat('0.00', locale).format(1),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.statsSeasonExplain,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.45,
                        color: context.palette.textSecondary,
                      ),
                    ),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    l10n.statsSeasonNoHistory,
                    key: const Key('stats.season.noHistory'),
                    style: TextStyle(
                      fontSize: 13,
                      color: context.palette.textSecondary,
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 22),
        Text(
          l10n.statsSeasonHabitsTitle,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: context.palette.ink,
          ),
        ),
        const SizedBox(height: 10),
        for (final h in season.visibleHabits) ...[
          _HabitRow(state: h, accountName: accountNames[h.habit.accountId]),
          const SizedBox(height: 10),
        ],
        if (season.foldedHabits.isNotEmpty) ...[
          if (_expanded)
            for (final h in season.foldedHabits) ...[
              _HabitRow(state: h, accountName: accountNames[h.habit.accountId]),
              const SizedBox(height: 10),
            ]
          else
            InkWell(
              key: const Key('stats.season.moreHabits'),
              borderRadius: BorderRadius.circular(22),
              onTap: () => setState(() => _expanded = true),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                child: Text(
                  l10n.statsSeasonMoreHabits(season.foldedHabits.length),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: context.palette.ink,
                  ),
                ),
              ),
            ),
        ],
        if (season.deletedHabits.isNotEmpty)
          InkWell(
            key: const Key('stats.season.deletedHabits'),
            borderRadius: BorderRadius.circular(22),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => const _DeletedHabitsSheet(),
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              child: Text(
                l10n.habitDeletedCount(season.deletedHabits.length),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: context.palette.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The deleted habits, each with a button that restores it (enabled).
class _DeletedHabitsSheet extends ConsumerWidget {
  const _DeletedHabitsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(accountFilterProvider);
    final deleted =
        ref.watch(seasonProvider(filter)).value?.deletedHabits ??
        const <AnnualHabit>[];
    return BottomSheetScaffold(
      title: l10n.habitDeletedSheetTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final h in deleted)
            Row(
              children: [
                Expanded(
                  child: Text(
                    h.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                ),
                TextButton(
                  key: Key('habit.${h.key}.restore'),
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  onPressed: () =>
                      ref.read(annualHabitRepositoryProvider).restore(h.key),
                  child: Text(l10n.habitRestore),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.season});

  final Season season;

  static const _maxHeight = 110.0;
  static const _valueHeight = 16.0;
  static const _labelHeight = 16.0;
  static const _labelGap = 6.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final max = season.coefficients.reduce((a, b) => a > b ? a : b);
    final number = NumberFormat('0.00', locale);
    return Stack(
      children: [
        // The dotted line at coefficient 1.00.
        Positioned(
          left: 0,
          right: 0,
          bottom: _labelHeight + _labelGap + _maxHeight / max,
          child: CustomPaint(
            key: const Key('stats.season.unitLine'),
            size: const Size.fromHeight(1),
            painter: _DottedLine(p.ink),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var m = 1; m <= 12; m++)
              Expanded(
                child: Semantics(
                  key: Key('stats.season.bar.$m'),
                  container: true,
                  selected: m == season.currentMonth || m == season.nextMonth,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: _valueHeight,
                        child: season.showsValue(m)
                            ? Text(
                                number.format(season.coefficients[m - 1]),
                                key: Key('stats.season.bar.$m.value'),
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight:
                                      m == season.currentMonth ||
                                          m == season.nextMonth
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              )
                            : null,
                      ),
                      Container(
                        height: _maxHeight * season.coefficients[m - 1] / max,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color:
                              m == season.currentMonth || m == season.nextMonth
                              ? p.ink
                              : p.ink.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: _labelGap),
                      SizedBox(
                        height: _labelHeight,
                        child: Text(
                          DateFormat.MMMMd(locale)
                              .dateSymbols
                              .NARROWMONTHS[m - 1],
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DottedLine extends CustomPainter {
  const _DottedLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, 0), Offset(x + 3, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DottedLine old) => old.color != color;
}

class _HabitRow extends ConsumerWidget {
  const _HabitRow({required this.state, required this.accountName});

  final AnnualHabitState state;
  final String? accountName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final habit = state.habit;
    final w = habit.window;
    final month = DateFormat.MMM(locale).format(DateTime(2000, w.month));
    final years = habit.occurrences.keys.toList()..sort();
    final history = [
      for (final y in years)
        l10n.statsSeasonYear(
          '$y',
          habit.occurrences[y]!.format(locale, dropZeroCents: true),
        ),
    ].join(' · ');
    final detail = [
      l10n.statsSeasonWindow('${w.startDay}', '${w.endDay}', month),
      ?accountName,
    ].join(' · ');
    final key = 'stats.season.habit.${habit.key}';
    return Dismissible(
      key: Key(key),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => deleteHabitWithUndo(
        context,
        ref,
        habitKey: habit.key,
        wasEnabled: state.enabled,
      ),
      background: Container(
        decoration: BoxDecoration(
          color: p.negative,
          borderRadius: BorderRadius.circular(22),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline_rounded, color: p.card),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  Text(
                    history,
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.statsSeasonEstimate(
                habit.estimate.format(locale, dropZeroCents: true),
              ),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            Switch(
              key: Key('$key.switch'),
              value: state.enabled,
              onChanged: (v) => ref
                  .read(annualHabitRepositoryProvider)
                  .setEnabled(habit.key, enabled: v),
            ),
            IconButton(
              key: Key('habit.${habit.key}.delete'),
              tooltip: l10n.habitDelete,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(Icons.delete_outline_rounded, color: p.textSecondary),
              onPressed: () => deleteHabitWithUndo(
                context,
                ref,
                habitKey: habit.key,
                wasEnabled: state.enabled,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
