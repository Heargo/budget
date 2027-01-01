import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/navigation.dart';
import '../../../application/people_stats.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/round_icon_button.dart';
import 'categories_tab.dart';
import 'evolution_tab.dart';
import 'people_tab.dart';
import 'savings_tab.dart';
import 'season_tab.dart';
import 'stats_filter.dart';
import 'stats_tab_bar.dart';
import 'trend_tab.dart';

/// The statistics tab and its sub-tabs.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key, this.onOpenSettings});

  /// Opens the settings screen (navigation is the shell's job).
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    var tab = ref.watch(statsTabProvider);
    final joint = ref.watch(jointAccountsProvider);
    // The last joint account is gone while its tab was chosen.
    if (tab == StatsTab.people && (joint?.isEmpty ?? false)) {
      tab = StatsTab.evolution;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ref.read(statsTabProvider.notifier).select(StatsTab.evolution);
        }
      });
    }
    return ColoredBox(
      color: p.ink,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RoundIconButton(
                    key: const Key('stats.back'),
                    icon: Icons.arrow_back_rounded,
                    color: p.card,
                    tooltip: l10n.backTooltip,
                    onTap: () =>
                        ref.read(mainTabProvider.notifier).select(MainTab.home),
                  ),
                  const Expanded(child: Center(child: StatsFilterButton())),
                  RoundIconButton(
                    key: const Key('stats.settings'),
                    icon: Icons.tune_rounded,
                    color: p.a3,
                    tooltip: l10n.settingsTooltip,
                    onTap: onOpenSettings,
                  ),
                ],
              ),
            ),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(32),
                  ),
                ),
                child: ListView(
                  padding: EdgeInsets.only(
                    top: 12,
                    bottom: navBarClearance(context),
                  ),
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: p.textSecondary.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.statsTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(height: 16),
                    StatsTabBar(
                      selected: tab,
                      showPeople: joint?.isNotEmpty ?? false,
                      onSelect: ref.read(statsTabProvider.notifier).select,
                    ),
                    const SizedBox(height: 18),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: switch (tab) {
                        StatsTab.evolution => const EvolutionTab(),
                        StatsTab.categories => const CategoriesTab(),
                        StatsTab.people => const PeopleTab(),
                        StatsTab.savings => const SavingsTab(),
                        StatsTab.season => const SeasonTab(),
                        StatsTab.trend => const TrendTab(),
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
