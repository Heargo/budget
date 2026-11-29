import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/stats.dart';
import '../../../domain/stats/category_breakdown.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/chart_card.dart';

/// The month's spending by category: donut, legend and one row per category.
class CategoriesTab extends ConsumerStatefulWidget {
  const CategoriesTab({super.key});

  @override
  ConsumerState<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends ConsumerState<CategoriesTab> {
  /// Index of the slice being touched; its tooltip replaces the total.
  final _touched = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _touched.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final series = chartSeriesColors(p);
    final filter = ref.watch(accountFilterProvider);
    final items = ref.watch(categoryBreakdownProvider(filter)).value;
    if (items == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartCard(
          title: l10n.statsCategoriesTitle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              SizedBox(
                key: const Key('stats.categories.donut'),
                height: 150,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 46,
                        pieTouchData: PieTouchData(
                          enabled: true,
                          touchCallback: (event, response) {
                            final index =
                                response?.touchedSection?.touchedSectionIndex;
                            final next = event.isInterestedForInteractions
                                ? index
                                : null;
                            if (next != null && next < 0) return;
                            if (next != _touched.value) _touched.value = next;
                          },
                        ),
                        sections: [
                          for (var i = 0; i < items.length; i++)
                            PieChartSectionData(
                              value: items[i].spent.cents.toDouble(),
                              color: series[i % series.length],
                              radius: 28,
                              showTitle: false,
                            ),
                        ],
                      ),
                    ),
                    ValueListenableBuilder<int?>(
                      valueListenable: _touched,
                      builder: (context, index, _) {
                        final c = index == null || index >= items.length
                            ? null
                            : items[index];
                        return ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 84),
                          child: c == null
                              ? Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      categoriesTotal(items)
                                          .formatRounded(locale),
                                      key: const Key('stats.categories.total'),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      l10n.statsCategoriesSpent,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ],
                                )
                              : Text(
                                  key: const Key('stats.categories.touched'),
                                  l10n.statsCategoriesTooltip(
                                    c.category.name,
                                    c.spent.format(locale),
                                    '${c.share}',
                                  ),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Column(
                key: const Key('stats.categories.legend'),
                children: [
                  for (var i = 0; i < items.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: i == 0
                            ? null
                            : Border(
                                top: BorderSide(
                                  color: p.ink.withValues(alpha: 0.08),
                                ),
                              ),
                      ),
                      child: Row(
                        children: [
                          _Dot(color: series[i % series.length], size: 12),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              items[i].category.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          SizedBox(
                            width: 48,
                            child: Text(
                              '${items[i].share} %',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 12,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 76),
                            child: Text(
                              items[i].spent.formatRounded(locale),
                              maxLines: 1,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final c in items) ...[
          _Row(key: Key('stats.categories.row.${c.category.id}'), item: c),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.item});

  final CategorySpending item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final budget = item.category.monthlyBudget;
    final delta = item.vsPreviousMonth;
    final color = p.resolve(item.category.colorRef);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          _Dot(color: color, size: 14),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.category.name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                    if (delta != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        key: Key('stats.categories.delta.${item.category.id}'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${delta > 0
                              ? '+'
                              : delta < 0
                              ? '−'
                              : ''}${delta.abs()} %',
                          style: TextStyle(fontSize: 11, color: p.ink),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  budget == null
                      ? l10n.statsNoBudget
                      : l10n.statsBudgetLeft(
                          budget.format(locale),
                          (budget - item.spent).format(locale),
                        ),
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            item.spent.format(locale),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, this.size = 10});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}
