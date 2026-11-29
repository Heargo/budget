import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/stats.dart';
import '../../../domain/money.dart';
import '../../../domain/stats/cumulative_series.dart';
import '../../../domain/stats/nice_ticks.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/chart_card.dart';
import '../../widgets/chart_legend.dart';

const _valueHeight = 14.0;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _capitalized(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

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
    final lastYearShort = DateFormat.yMMM(locale).format(lastYear);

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
        ChartCard(
          color: p.a1,
          title: l10n.statsCumulativeTitle,
          subtitle: DateFormat.MMMd(locale).format(data.today),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 8,
                children: [
                  Text(
                    data.spent.format(locale),
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    l10n.statsForecastPlanned(data.forecast.format(locale)),
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _CumulativeChart(data: data),
              const SizedBox(height: 10),
              ChartLegend(
                items: [
                  ChartLegendItem(
                    marker: ChartLegendMarker.solid,
                    label: l10n.statsLegendThisMonth,
                    value: data.spent.formatRounded(locale),
                    color: p.ink,
                  ),
                  ChartLegendItem(
                    marker: ChartLegendMarker.dotted,
                    label: l10n.statsLegendProjection,
                    value: data.forecast.formatRounded(locale),
                    color: p.ink,
                  ),
                  if (data.series.average case final avg?)
                    ChartLegendItem(
                      marker: ChartLegendMarker.dashed,
                      label: l10n.statsLegendAverage,
                      value: avg.last.amount.formatRounded(locale),
                      color: p.textSecondary,
                    ),
                  if (data.series.lastYear case final ly?)
                    ChartLegendItem(
                      marker: ChartLegendMarker.dashed,
                      label: _capitalized(lastYearShort),
                      value: ly.last.amount.formatRounded(locale),
                      color: p.accent,
                    ),
                  if (data.budget.cents > 0)
                    ChartLegendItem(
                      marker: ChartLegendMarker.dashed,
                      label: l10n.statsLegendBudget,
                      value: data.budget.formatRounded(locale),
                      color: p.ink.withValues(alpha: 0.5),
                    ),
                ],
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
        const SizedBox(height: 14),
        ChartCard(
          color: p.a2,
          title: l10n.statsDailyTitle,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              height: 150,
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
                        child: ExcludeSemantics(
                          child: Column(
                            children: [
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, box) {
                                    final room = box.maxHeight - _valueHeight;
                                    return Column(
                                      mainAxisAlignment: MainAxisAlignment.end,
                                      children: [
                                        if (d.amount.cents > 0)
                                          SizedBox(
                                            height: _valueHeight,
                                            child: Text(
                                              d.amount.formatRounded(locale),
                                              key: Key(
                                                'stats.dayBar.${DateFormat('yyyy-MM-dd').format(d.date)}.value',
                                              ),
                                              maxLines: 1,
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: p.ink,
                                              ),
                                            ),
                                          ),
                                        SizedBox(
                                          width: double.infinity,
                                          height: d.amount.cents == 0
                                              ? 2
                                              : room * d.amount.cents / maxDay,
                                          child: FractionallySizedBox(
                                            widthFactor: 0.6,
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                color:
                                                    _sameDay(d.date, data.today)
                                                    ? p.accent
                                                    : p.ink.withValues(
                                                        alpha: 0.75,
                                                      ),
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${DateFormat.E(locale).format(d.date)} ${d.date.day}',
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 10,
                                  color: p.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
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

const _leftReserved = 48.0;
const _bottomReserved = 22.0;
const _chartHeight = 176.0;

/// The cumulative line chart: axes, series, budget line and the touch
/// tooltip. Values are read in the legend, never drawn on the curves.
class _CumulativeChart extends StatelessWidget {
  const _CumulativeChart({required this.data});

  final Evolution data;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final today = data.series.actual.last;
    final lastDay = data.series.projection.last.day;
    final average = data.series.average;
    final lastYear = data.series.lastYear;
    final top = [
      data.spent,
      data.forecast,
      data.budget,
      ?average?.last.amount,
      ?lastYear?.last.amount,
    ].reduce((a, b) => a.cents >= b.cents ? a : b);
    final ticks = niceTicks(top, 3);
    final maxY = ticks.last.cents / 100;
    // Hairline of the card colour so a tick stays readable over a curve.
    final axisStyle = TextStyle(
      fontSize: 10,
      color: p.textSecondary,
      shadows: [
        for (final o in const [
          Offset(-1, 0),
          Offset(1, 0),
          Offset(0, -1),
          Offset(0, 1),
        ])
          Shadow(color: p.a1, offset: o),
      ],
    );
    final dayTicks = {1, 8, 15, 22, lastDay};

    String dayLabel(int day) {
      final month = DateFormat.MMM(locale)
          .format(DateTime(data.today.year, data.today.month));
      return day == 1 || day == lastDay ? '$day $month' : '$day';
    }

    LineChartBarData series(
      List<CumulativePoint> points,
      Color color, {
      double width = 1.5,
      List<int>? dash,
    }) => LineChartBarData(
      spots: [
        for (final pt in points)
          FlSpot(pt.day.toDouble(), pt.amount.cents / 100),
      ],
      color: color,
      barWidth: width,
      dashArray: dash,
      dotData: const FlDotData(show: false),
    );

    return SizedBox(
      height: _chartHeight,
      child: LineChart(
        LineChartData(
          minX: 1,
          maxX: lastDay.toDouble(),
          minY: 0,
          maxY: maxY,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            show: true,
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: _leftReserved,
                interval: ticks[1].cents / 100,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    Money((v * 100).round()).formatRounded(locale),
                    style: axisStyle,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: _bottomReserved,
                interval: 1,
                getTitlesWidget: (v, meta) => dayTicks.contains(v)
                    ? SideTitleWidget(
                        meta: meta,
                        child: Text(dayLabel(v.toInt()), style: axisStyle),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              if (data.budget.cents > 0)
                HorizontalLine(
                  y: data.budget.cents / 100,
                  color: p.ink.withValues(alpha: 0.5),
                  strokeWidth: 1,
                  dashArray: [3, 4],
                ),
            ],
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => p.card,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  s.barIndex != 0 && s.barIndex != 1 ||
                          s.barIndex == 1 && s.x.toInt() == today.day
                      ? null
                      : LineTooltipItem(
                          l10n.statsEvolutionTooltip(
                            DateFormat.MMMd(locale).format(
                              DateTime(
                                data.today.year,
                                data.today.month,
                                s.x.toInt(),
                              ),
                            ),
                            Money((s.y * 100).round()).format(locale),
                          ),
                          TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
              ],
            ),
          ),
          lineBarsData: [
            series(data.series.actual, p.ink, width: 2.5).copyWith(
              dotData: FlDotData(
                show: true,
                checkToShowDot: (spot, _) => spot.x.toInt() == today.day,
                getDotPainter: (spot, percent, bar, index) =>
                    FlDotCirclePainter(
                      radius: 4,
                      color: p.ink,
                      strokeColor: p.a1,
                      strokeWidth: 2,
                    ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: p.ink.withValues(alpha: 0.1),
              ),
            ),
            series(
              data.series.projection,
              p.ink,
              width: 2,
              dash: [1, 5],
            ).copyWith(isStrokeCapRound: true),
            if (average != null) series(average, p.textSecondary, dash: [5, 4]),
            if (lastYear != null) series(lastYear, p.accent, dash: [5, 4]),
          ],
        ),
      ),
    );
  }
}
