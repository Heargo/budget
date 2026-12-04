import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/forecast/balance_forecast.dart';
import '../../domain/money.dart';
import '../../domain/stats/axis_ticks.dart';
import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';
import 'chart_labels.dart';

/// The 30-day balance curve with its touch tooltip. [compact] adds the amount
/// of each event to the tooltip.
class BalanceCurve extends StatefulWidget {
  const BalanceCurve({super.key, required this.forecast, this.compact = false});

  final BalanceForecast forecast;
  final bool compact;

  @override
  State<BalanceCurve> createState() => _BalanceCurveState();
}

class _BalanceCurveState extends State<BalanceCurve> {
  static const _leftReserved = 56.0;
  static const _rightReserved = 8.0;
  static const _bottomReserved = 22.0;
  static const _axisFontSize = 10.0;

  int? _touched;

  void _touch(FlTouchEvent event, LineTouchResponse? response) {
    final spots = response?.lineBarSpots;
    final next = !event.isInterestedForInteractions || spots == null
        ? null
        : spots.firstOrNull?.spotIndex;
    if (next != _touched) setState(() => _touched = next);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final date = DateFormat.MMMd(locale);
    final forecast = widget.forecast;
    final points = forecast.points;
    final start = points.first.date;
    final last = points.length - 1;
    final eventDays = {
      for (final e in forecast.events) e.date.difference(start).inDays,
    };
    var lowIndex = 0;
    var highIndex = 0;
    for (final (i, pt) in points.indexed) {
      if (pt.balance.cents < points[lowIndex].balance.cents) lowIndex = i;
      if (pt.balance.cents > points[highIndex].balance.cents) highIndex = i;
    }
    final low = points[lowIndex].balance;
    final high = points[highIndex].balance;
    final range = (high.cents - low.cents) / 100;
    final pad = range > 0 ? range * 0.12 : 1.0;
    final minY = low.cents / 100 - pad;
    final maxY = high.cents / 100 + pad;
    final incomeDays = {
      for (final e in forecast.events)
        if (e.amount.cents > 0) e.date.difference(start).inDays,
    };
    final axisStyle = TextStyle(
      fontSize: _axisFontSize,
      color: p.textSecondary,
      shadows: [
        for (final d in const [
          Offset(-1, 0),
          Offset(1, 0),
          Offset(0, -1),
          Offset(0, 1),
        ])
          Shadow(color: p.card, offset: d),
      ],
    );

    return LayoutBuilder(
      builder: (context, box) {
        final plotW = box.maxWidth - _leftReserved - _rightReserved;
        final plotH = box.maxHeight - _bottomReserved;
        double xOf(int i) => _leftReserved + plotW * i / last;
        double yOf(double euros) =>
            plotH * (1 - (euros - minY) / (maxY - minY));

        Widget axisLabel(Money m, Color color) {
          final text = m.formatRounded(locale);
          return Positioned(
            left: 0,
            width: _leftReserved - 6,
            top: yOf(m.cents / 100) - 7,
            child: Text(
              text,
              textAlign: TextAlign.right,
              maxLines: 1,
              style: axisStyle.copyWith(color: color),
            ),
          );
        }

        final axis = <(Money, Color)>[
          for (final m in axisTicks(low, high))
            (m, m.cents == 0 && low.cents < 0 ? p.negative : p.textSecondary),
        ];
        final axisRects = [
          for (final (m, _) in axis)
            Rect.fromLTWH(
              0,
              yOf(m.cents / 100) - 7,
              _leftReserved,
              measureLabel(m.formatRounded(locale), axisStyle).height,
            ),
        ];
        final axisVisible = visibleLabels(axisRects);

        final touched = _touched;
        Widget? tooltip;
        if (touched != null && touched < points.length) {
          final pt = points[touched];
          final labels = [
            for (final e in forecast.events)
              if (e.date.difference(start).inDays == touched &&
                  e.label.isNotEmpty)
                widget.compact
                    ? '${e.label} ${e.amount.format(locale)}'
                    : e.label,
          ];
          final x = xOf(touched);
          tooltip = Positioned(
            top: 0,
            left: x < box.maxWidth / 2 ? x + 8 : null,
            right: x < box.maxWidth / 2 ? null : box.maxWidth - x + 8,
            child: IgnorePointer(
              child: Container(
                key: const Key('balance.tooltip'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: p.a2,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      date.format(pt.date),
                      style: TextStyle(fontSize: 11, color: p.ink),
                    ),
                    Text(
                      pt.balance.format(locale),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: pt.balance.cents < 0 ? p.negative : p.ink,
                      ),
                    ),
                    for (final label in labels)
                      Text(label, style: TextStyle(fontSize: 11, color: p.ink)),
                  ],
                ),
              ),
            ),
          );
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: _leftReserved,
              right: _rightReserved,
              top: 0,
              bottom: _bottomReserved,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: last.toDouble(),
                  minY: minY,
                  maxY: maxY,
                  gridData: const FlGridData(show: false),
                  extraLinesData: ExtraLinesData(
                    horizontalLines: [
                      for (final (m, _) in axis)
                        HorizontalLine(
                          y: m.cents / 100,
                          color: p.ink.withValues(alpha: 0.08),
                          strokeWidth: 1,
                        ),
                    ],
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: const FlTitlesData(show: false),
                  lineTouchData: LineTouchData(
                    touchCallback: _touch,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipItems: (spots) => <LineTooltipItem?>[
                        for (final _ in spots) null,
                      ],
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (final (i, pt) in points.indexed)
                          FlSpot(i.toDouble(), pt.balance.cents / 100),
                      ],
                      color: p.ink,
                      barWidth: 2.5,
                      dotData: FlDotData(
                        checkToShowDot: (spot, _) =>
                            spot.x.round() == lowIndex ||
                            eventDays.contains(spot.x.round()),
                        getDotPainter: (spot, percent, bar, index) =>
                            spot.x.round() == lowIndex
                            ? FlDotCirclePainter(
                                radius: 4.5,
                                color: low.cents < 0 ? p.negative : p.ink,
                                strokeWidth: 0,
                              )
                            : FlDotCirclePainter(
                                radius: 4,
                                color: incomeDays.contains(spot.x.round())
                                    ? p.a2
                                    : p.card,
                                strokeWidth: 1.5,
                                strokeColor: p.ink,
                              ),
                      ),
                      belowBarData: BarAreaData(show: true, color: p.a1),
                    ),
                  ],
                ),
              ),
            ),
            for (final (i, (m, color)) in axis.indexed)
              if (axisVisible[i]) axisLabel(m, color),
            for (final i in [0, 10, 20, 30])
              if (i <= last)
                Positioned(
                  left: xOf(i) - 30,
                  width: 60,
                  top: plotH + 6,
                  child: Text(
                    i == 0
                        ? l10n.balanceAxisToday
                        : date.format(points[i].date),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    style: axisStyle,
                  ),
                ),
            ?tooltip,
          ],
        );
      },
    );
  }
}
