import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/forecast.dart';
import '../../../domain/forecast/balance_forecast.dart';
import '../../../domain/model/account.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/balance_curve.dart';
import '../../widgets/chart_legend.dart';
import '../../widgets/forecast_tile.dart';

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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: p.ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.balanceTitle(account.name),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  l10n.balanceDays30,
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
              ],
            ),
            if (forecast != null) ...[
              const SizedBox(height: 16),
              SizedBox(height: 168, child: BalanceCurve(forecast: forecast)),
              const SizedBox(height: 10),
              ChartLegend(
                items: [
                  ChartLegendItem(
                    marker: ChartLegendMarker.solid,
                    label: l10n.balanceLegendBalance,
                    color: p.ink,
                  ),
                  ChartLegendItem(
                    marker: ChartLegendMarker.outlinedCircle,
                    label: l10n.balanceLegendIncome,
                    color: p.ink,
                    fill: p.a2,
                  ),
                  ChartLegendItem(
                    marker: ChartLegendMarker.outlinedCircle,
                    label: l10n.balanceLegendDebit,
                    color: p.ink,
                  ),
                  ChartLegendItem(
                    marker: ChartLegendMarker.circle,
                    label: l10n.balanceLegendLow,
                    color: p.ink,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ForecastTile(
                      key: const Key('balance.in30'),
                      color: p.bg,
                      label: l10n.balanceIn30,
                      value: forecast.points.last.balance.format(locale),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ForecastTile(
                      key: const Key('balance.low'),
                      color: p.bg,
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
      ),
    );
  }

  static BalancePoint _low(BalanceForecast f) =>
      f.points.reduce((a, b) => b.balance.cents < a.balance.cents ? b : a);
}
