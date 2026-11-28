import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/stats.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/dark_card.dart';

/// Spending of the last 6 months, with the budget line and the forecast part.
class TrendTab extends ConsumerWidget {
  const TrendTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final filter = ref.watch(accountFilterProvider);
    final trend = ref.watch(trendProvider(filter)).value;
    if (trend == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DarkCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.statsTrendTitle,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _Bars(trend: trend),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.statsTrendForecastTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.statsTrendForecastBody,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.trend});

  final Trend trend;

  static const _maxHeight = 130.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    var max = trend.budget.cents;
    for (final m in trend.months) {
      final total = m.actual.cents + m.projected.cents;
      if (total > max) max = total;
    }
    if (max == 0) max = 1;
    double h(int cents) => _maxHeight * cents / max;
    String key(DateTime m) => '${m.year}-${m.month.toString().padLeft(2, '0')}';

    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          bottom: 26 + h(trend.budget.cents),
          child: Container(
            key: const Key('stats.trend.budgetLine'),
            height: 1,
            color: p.accent,
          ),
        ),
        if (trend.budget.cents > 0)
          Positioned(
            left: 0,
            bottom: 28 + h(trend.budget.cents),
            child: Text(
              '${l10n.statsTrendBudget} ${trend.budget.format(locale, dropZeroCents: true)}',
              style: TextStyle(fontSize: 10, color: p.accent),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final m in trend.months)
              Expanded(
                child: Column(
                  key: Key('stats.trend.bar.${key(m.month)}'),
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      m.projected.cents > 0
                          ? '${m.actual.formatRounded(locale)}\n'
                                '${l10n.statsTrendProjected(m.projected.formatRounded(locale))}'
                          : m.actual.formatRounded(locale),
                      key: Key('stats.trend.bar.${key(m.month)}.value'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10),
                    ),
                    const SizedBox(height: 2),
                    if (m.projected.cents > 0)
                      Container(
                        height: h(m.projected.cents),
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: p.a1.withValues(alpha: 0.4),
                          border: Border.all(color: p.a1),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                        ),
                      ),
                    Container(
                      height: h(m.actual.cents),
                      margin: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: p.a1,
                        borderRadius: BorderRadius.vertical(
                          top: m.projected.cents > 0
                              ? Radius.zero
                              : const Radius.circular(6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      key: Key('stats.trend.label.${key(m.month)}'),
                      height: 20,
                      child: Text(
                        toBeginningOfSentenceCase(
                          DateFormat.MMM(locale).format(m.month),
                          locale,
                        ),
                        style: const TextStyle(fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
