import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/entry.dart';
import '../../../application/forecast.dart';
import '../../../application/providers.dart';
import '../../../application/stats.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/dark_card.dart';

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
    final filter = ref.watch(accountFilterProvider);
    final season = ref.watch(seasonProvider(filter)).value;
    if (season == null) return const SizedBox.shrink();
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final accountNames = {for (final a in accounts) a.id: a.shortName};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DarkCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.statsSeasonTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _Bars(season: season),
            ],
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
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.season});

  final Season season;

  static const _maxHeight = 110.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final max = season.coefficients.reduce((a, b) => a > b ? a : b);
    return Row(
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
                  Container(
                    height: _maxHeight * season.coefficients[m - 1] / max,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: m == season.currentMonth || m == season.nextMonth
                          ? p.ink
                          : p.a1,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    DateFormat.MMMMd(locale).dateSymbols.NARROWMONTHS[m - 1],
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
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
    return Container(
      key: Key(key),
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
        ],
      ),
    );
  }
}
