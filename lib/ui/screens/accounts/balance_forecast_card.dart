import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/forecast.dart';
import '../../../domain/forecast/balance_forecast.dart';
import '../../../domain/model/account.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/chart_labels.dart';
import '../../widgets/dark_card.dart';

/// "Solde prévu · account": the 30-day balance curve, its two tiles and the
/// switch for the estimated variable spending.
class BalanceForecastCard extends ConsumerWidget {
  const BalanceForecastCard({super.key, required this.account});

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final include = ref.watch(includeVariableProvider);
    final result = ref.watch(balanceForecastProvider(account.id)).value;
    final date = DateFormat.MMMd(locale);
    final forecast = result?.forecast;
    return DarkCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.balanceTitle(account.name),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          if (forecast != null) ...[
            const SizedBox(height: 16),
            SizedBox(height: 168, child: _Curve(forecast: forecast)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Tile(
                    key: const Key('balance.in30'),
                    color: p.a2,
                    label: l10n.balanceIn30,
                    value: forecast.points.last.balance.format(locale),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Tile(
                    key: const Key('balance.low'),
                    color: p.a3,
                    label: l10n.balanceLow(date.format(_low(forecast).date)),
                    value: _low(forecast).balance.format(locale),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.balanceIncludeVariable(
                      result!.dailyVariable.format(locale),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                Switch(
                  key: const Key('balance.includeVariable'),
                  value: include,
                  onChanged: ref.read(includeVariableProvider.notifier).set,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static BalancePoint _low(BalanceForecast f) =>
      f.points.reduce((a, b) => b.balance.cents < a.balance.cents ? b : a);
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

class _Curve extends StatefulWidget {
  const _Curve({required this.forecast});

  final BalanceForecast forecast;

  @override
  State<_Curve> createState() => _CurveState();
}

class _CurveState extends State<_Curve> {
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
    final lowColor = low.cents < 0 ? p.negative : p.a2;
    final axisStyle = TextStyle(fontSize: _axisFontSize, color: p.a1);
    const lowStyle = TextStyle(fontSize: 11, fontWeight: FontWeight.w700);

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
          (low, low.cents < 0 ? p.negative : p.a1),
          if (high.cents != low.cents)
            (high, high.cents < 0 ? p.negative : p.a1),
          if (low.cents < 0 && high.cents > 0) (const Money(0), p.negative),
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

        final lowText = low.formatRounded(locale);
        final lowSize = measureLabel(lowText, lowStyle);
        final lowX = xOf(lowIndex);
        final lowLeft = (lowX - lowSize.width / 2).clamp(
          _leftReserved,
          box.maxWidth - lowSize.width,
        );

        final touched = _touched;
        Widget? tooltip;
        if (touched != null && touched < points.length) {
          final pt = points[touched];
          final labels = [
            for (final e in forecast.events)
              if (e.date.difference(start).inDays == touched &&
                  e.label.isNotEmpty)
                e.label,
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
                      color: p.a1,
                      barWidth: 2.5,
                      dotData: FlDotData(
                        checkToShowDot: (spot, _) =>
                            spot.x.round() == lowIndex ||
                            eventDays.contains(spot.x.round()),
                        getDotPainter: (spot, percent, bar, index) =>
                            spot.x.round() == lowIndex
                            ? FlDotCirclePainter(
                                radius: 4.5,
                                color: lowColor,
                                strokeWidth: 0,
                              )
                            : FlDotCirclePainter(
                                radius: 3.5,
                                color: p.a3,
                                strokeWidth: 0,
                              ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: p.a1.withValues(alpha: 0.25),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            for (final (i, (m, color)) in axis.indexed)
              if (axisVisible[i]) axisLabel(m, color),
            Positioned(
              left: lowLeft,
              top: yOf(low.cents / 100) - 8 - lowSize.height,
              child: IgnorePointer(
                child: Text(
                  lowText,
                  key: const Key('balance.lowLabel'),
                  style: lowStyle.copyWith(color: lowColor),
                ),
              ),
            ),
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
