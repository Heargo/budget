import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/stats.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/dark_card.dart';

/// "Cumul des dépenses", the two comparison tiles and the last 7 days.
class EvolutionTab extends ConsumerWidget {
  const EvolutionTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(accountFilterProvider);
    final data = ref.watch(evolutionProvider(filter)).value;
    if (data == null) return const SizedBox.shrink();
    final lastYear = DateTime(data.today.year - 1, data.today.month);
    final lastYearLabel = DateFormat.yMMMM(locale).format(lastYear);

    String percent(int? v) => v == null
        ? '–'
        : '${v > 0
              ? '+'
              : v < 0
              ? '−'
              : ''}${v.abs()} %';

    final maxDay = data.lastDays.fold<int>(
      1,
      (m, d) => d.amount.cents > m ? d.amount.cents : m,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DarkCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.statsCumulativeTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                data.spent.format(locale),
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 160,
                child: LineChart(
                  LineChartData(
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: const FlTitlesData(show: false),
                    lineTouchData: const LineTouchData(enabled: false),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (final pt in data.series.actual)
                            FlSpot(pt.day.toDouble(), pt.amount.cents / 100),
                        ],
                        color: p.a1,
                        barWidth: 2.5,
                        dotData: const FlDotData(show: false),
                        belowBarData: BarAreaData(
                          show: true,
                          color: p.a1.withValues(alpha: 0.25),
                        ),
                      ),
                      LineChartBarData(
                        spots: [
                          for (final pt in data.series.projection)
                            FlSpot(pt.day.toDouble(), pt.amount.cents / 100),
                        ],
                        color: p.a3,
                        barWidth: 2.5,
                        dashArray: [6, 5],
                        dotData: const FlDotData(show: false),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${l10n.statsForecastLegend} · ${data.forecast.format(locale)}',
                style: TextStyle(fontSize: 11, color: p.a3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Tile(
                key: const Key('stats.vsAverage'),
                color: p.a2,
                label: l10n.statsVsAverage,
                value: percent(data.vsAverage),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Tile(
                key: const Key('stats.vsLastYear'),
                color: p.a3,
                label: l10n.statsVsMonth(lastYearLabel),
                value: percent(data.vsLastYear),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        Text(
          l10n.statsDailyTitle,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final d in data.lastDays)
                Expanded(
                  child: Semantics(
                    key: Key(
                      'stats.dayBar.${DateFormat('yyyy-MM-dd').format(d.date)}',
                    ),
                    label: l10n.statsDayBarLabel(
                      DateFormat.MMMd(locale).format(d.date),
                      d.amount.format(locale),
                    ),
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        widthFactor: 0.6,
                        heightFactor: d.amount.cents == 0
                            ? 0.02
                            : d.amount.cents / maxDay,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: p.a1,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ink = context.palette.ink;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: ink)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}
