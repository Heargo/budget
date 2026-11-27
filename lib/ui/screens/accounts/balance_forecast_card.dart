import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/forecast.dart';
import '../../../domain/forecast/balance_forecast.dart';
import '../../../domain/model/account.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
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
            SizedBox(height: 140, child: _Curve(forecast: forecast)),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  date.format(forecast.points.first.date),
                  style: TextStyle(fontSize: 11, color: p.a1),
                ),
                Text(
                  date.format(forecast.points.last.date),
                  style: TextStyle(fontSize: 11, color: p.a1),
                ),
              ],
            ),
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

class _Curve extends StatelessWidget {
  const _Curve({required this.forecast});

  final BalanceForecast forecast;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final start = forecast.points.first.date;
    final eventDays = {
      for (final e in forecast.events) e.date.difference(start).inDays,
    };
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (final (i, pt) in forecast.points.indexed)
                FlSpot(i.toDouble(), pt.balance.cents / 100),
            ],
            color: p.a1,
            barWidth: 2.5,
            dotData: FlDotData(
              checkToShowDot: (spot, _) => eventDays.contains(spot.x.round()),
              getDotPainter: (spot, percent, bar, index) =>
                  FlDotCirclePainter(radius: 3.5, color: p.a3, strokeWidth: 0),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: p.a1.withValues(alpha: 0.25),
            ),
          ),
        ],
      ),
    );
  }
}
