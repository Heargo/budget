import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/providers.dart';
import '../../../application/stats.dart';
import '../../../domain/stats/category_breakdown.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/category_icons.dart';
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
    final filter = ref.watch(accountFilterProvider);
    final items = ref.watch(categoryBreakdownProvider(filter)).value;
    final rows = ref.watch(categoryRowsProvider(filter)).value;
    final now = ref.watch(clockProvider).now();
    final previous = DateFormat.MMM(locale)
        .format(DateTime(now.year, now.month - 1));
    if (items == null || rows == null) return const SizedBox.shrink();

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
                              color: p.resolve(items[i].category.colorRef),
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
                          _Dot(
                            color: p.resolve(items[i].category.colorRef),
                            size: 12,
                          ),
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
        Container(
          key: const Key('stats.categoryList'),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++)
                _Row(item: rows[i], first: i == 0, previous: previous),
            ],
          ),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  _Row({required this.item, required this.first, required this.previous})
    : super(key: Key('stats.categories.row.${item.category.id}'));

  final CategorySpending item;
  final bool first;

  /// Short name of the previous month ("oct.").
  final String previous;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final id = item.category.id;
    final budget = item.category.monthlyBudget;
    final delta = item.vsPreviousMonth;
    final color = p.resolve(item.category.colorRef);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: first ? null : Border(top: BorderSide(color: p.line)),
      ),
      child: Column(
        key: Key('stats.categoryRow.$id'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DecoratedBox(
                key: Key('stats.categoryRow.$id.icon'),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: SizedBox(
                  width: 36,
                  height: 36,
                  child: Icon(
                    categoryIcon(item.category.iconId),
                    size: 18,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.category.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ),
                    if (delta != null) ...[
                      const SizedBox(width: 8),
                      Padding(
                        key: Key('stats.categories.delta.$id'),
                        padding: EdgeInsets.zero,
                        child: Container(
                          key: Key('stats.categoryRow.$id.delta'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: delta > 0
                                ? p.a3
                                : delta < 0
                                ? p.a2
                                : p.bg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            l10n.statsVsPreviousMonth(
                              '${delta > 0
                                  ? '+'
                                  : delta < 0
                                  ? '−'
                                  : ''}${delta.abs()} %',
                              previous,
                            ),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                item.spent.format(locale),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
            ],
          ),
          if (budget != null && budget.cents > 0) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 6,
              child: DecoratedBox(
                key: Key('stats.categoryRow.$id.gauge'),
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: (item.spent.cents / budget.cents).clamp(
                      0.0,
                      1.0,
                    ),
                    heightFactor: 1,
                    child: DecoratedBox(
                      key: Key('stats.categoryRow.$id.gaugeFill'),
                      decoration: BoxDecoration(
                        color: p.ink,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            budget == null
                ? l10n.statsNoBudget
                : l10n.statsBudgetLeft(
                    budget.format(locale),
                    (budget - item.spent).format(locale),
                  ),
            style: TextStyle(fontSize: 10, color: p.textSecondary),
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
