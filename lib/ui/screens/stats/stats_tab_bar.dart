import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/navigation.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';

/// Horizontally scrolling tab bar of the statistics screen.
class StatsTabBar extends StatelessWidget {
  const StatsTabBar({
    super.key,
    required this.selected,
    required this.onSelect,
    required this.showPeople,
  });

  /// Whether there is a joint account, hence a People tab.
  final bool showPeople;
  final StatsTab selected;
  final ValueChanged<StatsTab> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final labels = {
      StatsTab.evolution: (l10n.statsTabEvolution, Icons.show_chart_rounded),
      StatsTab.categories: (l10n.statsTabCategories, Icons.pie_chart_rounded),
      StatsTab.people: (l10n.statsTabPeople, Icons.group_rounded),
      StatsTab.savings: (l10n.statsTabSavings, Icons.savings_rounded),
      StatsTab.season: (l10n.statsTabSeason, Icons.calendar_month_rounded),
      StatsTab.trend: (l10n.statsTabTrend, Icons.bar_chart_rounded),
    };
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Stack(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (final t in StatsTab.values)
                  if (showPeople || t != StatsTab.people)
                    _Tab(
                      tab: t,
                      label: labels[t]!.$1,
                      icon: labels[t]!.$2,
                      selected: t == selected,
                      onSelect: onSelect,
                    ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: 32,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [p.bg.withValues(alpha: 0), p.bg],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onSelect,
  });

  final StatsTab tab;
  final String label;
  final IconData icon;
  final bool selected;
  final ValueChanged<StatsTab> onSelect;

  /// Brings the tab to the middle, unless it already shows entirely.
  void _centerIfCut(BuildContext context) {
    final box = context.findRenderObject()!;
    final viewport = RenderAbstractViewport.of(box);
    final shown = Scrollable.of(context).position.pixels;
    if (shown <= viewport.getOffsetToReveal(box, 0).offset &&
        shown >= viewport.getOffsetToReveal(box, 1).offset) {
      return;
    }
    Scrollable.ensureVisible(
      context,
      alignment: 0.5,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.ink : p.textSecondary;
    return Semantics(
      key: Key('stats.tab.${tab.name}'),
      container: true,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () {
          onSelect(tab);
          _centerIfCut(context);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? p.ink : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
