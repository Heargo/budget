import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/stats.dart';
import '../../../domain/money.dart';
import '../../../domain/stats/nice_ticks.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/chart_labels.dart';
import '../../widgets/dark_card.dart';

const _valueHeight = 14.0;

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
              _CumulativeChart(data: data),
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
                                            color: p.a1,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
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
const _topReserved = 16.0;
const _chartHeight = 176.0;

/// The cumulative line chart: axes, projection, budget line, the labels of
/// today / end of projection / budget and the touch tooltip.
class _CumulativeChart extends StatelessWidget {
  const _CumulativeChart({required this.data});

  final Evolution data;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final today = data.series.actual.last;
    final end = data.series.projection.last;
    final lastDay = end.day;
    final top = [
      data.spent,
      data.forecast,
      data.budget,
    ].reduce((a, b) => a.cents >= b.cents ? a : b);
    final ticks = niceTicks(top, 3);
    final maxY = ticks.last.cents / 100;
    final axisStyle = TextStyle(
      fontSize: 10,
      color: p.card.withValues(alpha: 0.7),
    );
    final dayTicks = {1, 8, 15, 22, lastDay};

    return SizedBox(
      height: _chartHeight,
      child: LayoutBuilder(
        builder: (context, box) {
          final plotW = box.maxWidth - _leftReserved;
          const plotH = _chartHeight - _topReserved - _bottomReserved;
          double xOf(int day) =>
              _leftReserved + plotW * (day - 1) / (lastDay - 1);
          double yOf(Money m) =>
              _topReserved + plotH * (1 - m.cents / 100 / maxY);

          const labelStyle = TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
          );
          final specs = [
            (
              key: 'stats.evolution.todayLabel',
              money: today.amount,
              exact: l10n.statsEvolutionSpentLabel(today.amount.format(locale)),
              color: p.a1,
              x: xOf(today.day),
              y: yOf(today.amount),
              alignRight: true,
            ),
            (
              key: 'stats.evolution.forecastLabel',
              money: end.amount,
              exact: l10n.statsEvolutionForecastLabel(
                end.amount.format(locale),
              ),
              color: p.a3,
              x: xOf(end.day),
              y: yOf(end.amount),
              alignRight: true,
            ),
            if (data.budget.cents > 0)
              (
                key: 'stats.evolution.budgetLabel',
                money: data.budget,
                exact: l10n.statsEvolutionBudgetLabel(
                  data.budget.format(locale),
                ),
                color: p.accent,
                x: _leftReserved + 4,
                y: yOf(data.budget),
                alignRight: false,
              ),
          ];
          final rects = <Rect>[];
          final texts = <String>[];
          for (final s in specs) {
            final text = s.money.formatRounded(locale);
            texts.add(text);
            final size = measureLabel(text, labelStyle);
            final left = s.alignRight ? s.x - size.width : s.x;
            rects.add(
              Rect.fromLTWH(
                left,
                s.y - 6 - size.height,
                size.width,
                size.height,
              ),
            );
          }
          final visible = visibleLabels(rects);

          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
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
                                  child: Text('${v.toInt()}', style: axisStyle),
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
                            color: p.accent,
                            strokeWidth: 1,
                            dashArray: [4, 4],
                          ),
                      ],
                    ),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) => p.card,
                        getTooltipItems: (spots) => [
                          for (final s in spots)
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
              for (var i = 0; i < specs.length; i++)
                if (visible[i])
                  Positioned(
                    left: rects[i].left,
                    top: rects[i].top,
                    child: Semantics(
                      key: Key(specs[i].key),
                      label: specs[i].exact,
                      excludeSemantics: true,
                      child: Text(
                        texts[i],
                        maxLines: 1,
                        style: labelStyle.copyWith(color: specs[i].color),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}
