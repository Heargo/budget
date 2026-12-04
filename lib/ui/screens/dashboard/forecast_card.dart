import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/forecast.dart';
import '../../../application/navigation.dart';
import '../../../domain/forecast/balance_forecast.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/balance_curve.dart';
import '../../widgets/forecast_tile.dart';

/// The Solde prévu card of the carousel: the compact 30-day curve of the
/// accounts the home filter covers, its two tiles and a link to Comptes.
class HomeForecastCard extends ConsumerWidget {
  const HomeForecastCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(accountFilterProvider);
    final forecast = ref
        .watch(filterBalanceForecastProvider(filter))
        .value
        ?.forecast;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(28),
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
                    l10n.balanceLegendBalance,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                InkWell(
                  key: const Key('home.forecast.detail'),
                  onTap: () => ref
                      .read(mainTabProvider.notifier)
                      .select(MainTab.accounts),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      l10n.homeForecastDetail,
                      style: TextStyle(fontSize: 11, color: p.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
            if (forecast != null) ...[
              const SizedBox(height: 4),
              Expanded(child: BalanceCurve(forecast: forecast, compact: true)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ForecastTile(
                      key: const Key('home.forecast.in30'),
                      color: p.bg,
                      label: l10n.balanceIn30,
                      value: forecast.points.last.balance.format(locale),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ForecastTile(
                      key: const Key('home.forecast.low'),
                      color: p.bg,
                      label: l10n.balanceLow(
                        DateFormat.MMMd(locale).format(_low(forecast).date),
                      ),
                      value: _low(forecast).balance.format(locale),
                    ),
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
