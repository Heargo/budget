import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/navigation.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/segmented_toggle.dart';
import 'categories_tab.dart';
import 'evolution_tab.dart';
import 'season_tab.dart';

/// The statistics tab: "Evolution", "Categories" and "Season" tabs.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tab = ref.watch(statsTabProvider);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
        children: [
          Text(
            l10n.statsTitle,
            style: TextStyle(
              fontSize: 31,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 18),
          SegmentedToggle(
            labels: [
              l10n.statsTabEvolution,
              l10n.statsTabCategories,
              l10n.statsTabSeason,
            ],
            selected: tab.index,
            onSelect: (i) =>
                ref.read(statsTabProvider.notifier).select(StatsTab.values[i]),
          ),
          const SizedBox(height: 18),
          switch (tab) {
            StatsTab.evolution => const EvolutionTab(),
            StatsTab.categories => const CategoriesTab(),
            StatsTab.season => const SeasonTab(),
          },
        ],
      ),
    );
  }
}
