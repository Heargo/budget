import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/stats.dart';
import '../../../domain/money.dart';
import '../../../domain/stats/cumulative_series.dart';
import '../../../domain/stats/daily_spending.dart';
import '../../../domain/stats/nice_ticks.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/chart_card.dart';
import '../../widgets/chart_legend.dart';
import 'evolution_chart.dart';

const _valueHeight = 14.0;

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _capitalized(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// "Cumul des dépenses", the two comparison tiles and the last 7 days.
class EvolutionTab extends ConsumerStatefulWidget {
  const EvolutionTab({super.key});

  @override
  ConsumerState<EvolutionTab> createState() => _EvolutionTabState();
}

class _EvolutionTabState extends ConsumerState<EvolutionTab> {
  /// Series put forward by the legend; null when none is.
  String? _forward;

  /// Day read on the chart; null when the bubble is closed.
  int? _day;

  void _toggle(String id) =>
      setState(() => _forward = _forward == id ? null : id);

  double _opacity(String id) {
    final f = _forward;
    if (f == null || f == id) return 1;
    return f == 'thisMonth' && id == 'projection' ? 1 : 0.15;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(accountFilterProvider);
    final data = ref.watch(evolutionProvider(filter)).value;
    if (data == null) return const SizedBox.shrink();
    final lastYearMonth = DateTime(data.today.year - 1, data.today.month);
    final lastYearLabel = DateFormat.yMMMM(locale).format(lastYearMonth);
    final lastYearShort = DateFormat.yMMM(locale).format(lastYearMonth);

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

    final lastDay = data.series.projection.last.day;
    final average = data.series.average;
    final lastYear = data.series.lastYear;
    EvolutionLine line(
      String id,
      Color color,
      double width,
      List<CumulativePoint> points, {
      List<double>? dash,
      EvolutionDot dot = EvolutionDot.none,
    }) => EvolutionLine(
      id: id,
      color: color,
      strokeWidth: width,
      dash: dash,
      opacity: _opacity(id),
      points: points,
      dot: dot,
    );
    final lines = [
      line('thisMonth', p.ink, 3, data.series.actual, dot: EvolutionDot.filled),
      line(
        'projection',
        p.ink,
        2.5,
        data.series.projection,
        dash: const [1, 5],
        dot: EvolutionDot.hollow,
      ),
      if (average != null)
        line('average', p.seriesAverage, 2, average, dot: EvolutionDot.filled),
      if (lastYear != null)
        line('lastYear', p.accent, 2, lastYear, dot: EvolutionDot.filled),
      if (data.budget.cents > 0)
        line(
          'budget',
          p.danger,
          1.5,
          [
            CumulativePoint(day: 1, amount: data.budget),
            CumulativePoint(day: lastDay, amount: data.budget),
          ],
          dash: const [6, 4],
        ),
    ];
    final names = {
      'thisMonth': l10n.statsLegendThisMonth,
      'projection': l10n.statsLegendProjection,
      'average': l10n.statsLegendAverage,
      'lastYear': _capitalized(lastYearShort),
      'budget': l10n.statsLegendBudget,
    };
    final values = {
      'thisMonth': data.spent,
      'projection': data.forecast,
      'average': ?average?.last.amount,
      'lastYear': ?lastYear?.last.amount,
      'budget': data.budget,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartCard(
          key: const Key('stats.evolution.card'),
          color: p.card,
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
              _chart(context, data, lines, names),
              const SizedBox(height: 10),
              ChartLegend(
                items: [
                  for (final line in lines)
                    ChartLegendItem(
                      marker: ChartLegendMarker.solid,
                      entryKey: Key('stats.evolution.legend.${line.id}'),
                      label: names[line.id]!,
                      value: values[line.id]!.formatRounded(locale),
                      color: line.color,
                      strokeWidth: line.strokeWidth,
                      dash: line.dash,
                      selected: _forward == line.id,
                      dimmed: line.opacity < 1,
                      onTap: () => _toggle(line.id),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.statsEvolutionHelp,
                style: TextStyle(fontSize: 10, color: p.textSecondary),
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
                color: p.card,
                label: l10n.statsVsAverage,
                value: percent(data.vsAverage),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Tile(
                key: const Key('stats.vsLastYear'),
                color: p.card,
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
          subtitle: l10n.statsDailySubtitle,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < data.lastDays.length; i++)
                  Expanded(
                    child: _DayBar(
                      index: i,
                      day: data.lastDays[i],
                      today: data.today,
                      maxCents: maxDay,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _chart(
    BuildContext context,
    Evolution data,
    List<EvolutionLine> lines,
    Map<String, String> names,
  ) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final lastDay = data.series.projection.last.day;
    final month = DateTime(data.today.year, data.today.month);
    final top = [
      for (final l in lines) l.points.map((pt) => pt.amount).reduce(_max),
    ].reduce(_max);
    final ticks = niceTicks(top, 3);
    final monthShort = DateFormat.MMM(locale).format(month);
    final lastYearLabel = DateFormat.yMMMM(locale)
        .format(DateTime(month.year - 1, month.month));
    final summary = [
      l10n.statsEvolutionSummary(
        DateFormat.MMMM(locale).format(month),
        data.spent.formatRounded(locale),
        data.today.day,
        data.forecast.formatRounded(locale),
      ),
      if (data.series.average case final avg?)
        l10n.statsEvolutionSummaryAverage(
          avg.last.amount.formatRounded(locale),
        ),
      if (data.series.lastYear case final ly?)
        '$lastYearLabel ${ly.last.amount.formatRounded(locale)}',
    ].join(', ');
    final day = _day;
    return EvolutionChart(
      key: const Key('stats.evolution.chart'),
      lines: lines,
      days: lastDay,
      tickCents: [for (final t in ticks) t.cents],
      tickLabels: [for (final t in ticks) t.formatRounded(locale)],
      dayLabels: {
        for (final d in {1, 8, 15, 22, lastDay})
          d: d == 1 || d == lastDay ? '$d $monthShort' : '$d',
      },
      areaColor: p.a1.withValues(alpha: 0.7),
      gridColor: p.line,
      tickColor: p.textSecondary,
      haloColor: p.card,
      semanticLabel: summary,
      selectedDay: day,
      onSelectDay: (d) => setState(() => _day = d),
      tip: day == null ? null : _tip(context, data, lines, names, day),
    );
  }

  Widget _tip(
    BuildContext context,
    Evolution data,
    List<EvolutionLine> lines,
    Map<String, String> names,
    int day,
  ) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final date = DateFormat.MMMd(locale)
        .format(DateTime(data.today.year, data.today.month, day));
    final title = day == data.today.day
        ? l10n.statsEvolutionTipToday(date)
        : day > data.today.day
        ? l10n.statsEvolutionTipForecast(date)
        : date;
    const style = TextStyle(fontSize: 11, height: 1.3);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        key: const Key('stats.evolution.tip'),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: p.ink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: p.card),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  key: const Key('stats.evolution.tip.date'),
                  style: style.copyWith(fontWeight: FontWeight.w600),
                ),
                for (final l in lines)
                  if (l.centsAt(day) case final cents?)
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(
                        key: Key('stats.evolution.tip.row.${l.id}'),
                        children: [
                          Container(
                            key: Key('stats.evolution.tip.row.${l.id}.dot'),
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: l.color,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.card),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(names[l.id]!, style: style),
                          const Expanded(child: SizedBox(width: 12)),
                          Text(
                            Money(cents).formatRounded(locale),
                            style: style.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Money _max(Money a, Money b) => a.cents >= b.cents ? a : b;

const _barWidth = 14.0;
const _trackHeight = 80.0;

/// One day of "Dépenses par jour": value, pill track with its bar, weekday.
class _DayBar extends StatelessWidget {
  const _DayBar({
    required this.index,
    required this.day,
    required this.today,
    required this.maxCents,
  });

  final int index;
  final DaySpending day;
  final DateTime today;
  final int maxCents;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final id = DateFormat('yyyy-MM-dd').format(day.date);
    final bar = 'stats.daily.bar.$index';
    return Semantics(
      key: Key('stats.dayBar.$id'),
      label: l10n.statsDayBarLabel(
        DateFormat.MMMd(locale).format(day.date),
        day.amount.format(locale),
      ),
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(
              key: day.amount.cents > 0 ? Key('stats.dayBar.$id.value') : null,
              height: _valueHeight,
              child: day.amount.cents > 0
                  ? Text(
                      day.amount.formatRounded(locale),
                      key: Key('$bar.value'),
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    )
                  : null,
            ),
            const SizedBox(height: 6),
            DecoratedBox(
              key: Key('stats.daily.track.$index'),
              decoration: BoxDecoration(
                color: p.card.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(_barWidth / 2),
              ),
              child: SizedBox(
                width: _barWidth,
                height: _trackHeight,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: DecoratedBox(
                    key: Key(bar),
                    decoration: BoxDecoration(
                      color: _sameDay(day.date, today) ? p.accent : p.ink,
                      borderRadius: BorderRadius.circular(_barWidth / 2),
                    ),
                    child: SizedBox(
                      width: _barWidth,
                      height: _trackHeight * day.amount.cents / maxCents,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${DateFormat.E(locale).format(day.date)} ${day.date.day}',
              maxLines: 1,
              style: TextStyle(fontSize: 10, color: p.textSecondary),
            ),
          ],
        ),
      ),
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: context.palette.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
        ],
      ),
    );
  }
}
