import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/dashboard/shown_period.dart';
import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../application/savings.dart';
import '../../../domain/forecast/account_filter.dart';
import '../../../domain/stats/savings.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/account_pill.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/segmented_toggle.dart';
import 'categories_tab.dart';
import 'evolution_tab.dart';
import 'savings_tab.dart';
import 'season_tab.dart';
import 'trend_tab.dart';

/// The statistics tab: "Evolution", "Categories", "Season" and "Trend" tabs.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key, this.onOpenSettings});

  /// Opens the settings screen (navigation is the shell's job).
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final tab = ref.watch(statsTabProvider);
    final filter = ref.watch(accountFilterProvider);
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final month = ref.watch(shownPeriodProvider).start;
    final scope = filter.accountId == null
        ? l10n.allAccountsPill
        : accounts
              .where((a) => a.id == filter.accountId)
              .map((a) => a.name)
              .firstOrNull;
    final header =
        '${scope ?? l10n.allAccountsPill} · '
        '${DateFormat.yMMM(locale).format(month)}';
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
                  Expanded(
                    child: Text(
                      header,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: p.card.withValues(alpha: 0.7),
                      ),
                    ),
                  ),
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
                  padding: EdgeInsets.fromLTRB(
                    20,
                    12,
                    20,
                    navBarClearance(context),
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
                    SegmentedToggle(
                      labels: [
                        l10n.statsTabEvolution,
                        l10n.statsTabCategories,
                        l10n.statsTabSavings,
                        l10n.statsTabSeason,
                        l10n.statsTabTrend,
                      ],
                      selected: tab.index,
                      onSelect: (i) => ref
                          .read(statsTabProvider.notifier)
                          .select(StatsTab.values[i]),
                    ),
                    const SizedBox(height: 12),
                    if (tab == StatsTab.savings)
                      _SavingsModePills(
                        mode: ref.watch(savingsViewProvider).mode,
                        onSelect: ref
                            .read(savingsViewProvider.notifier)
                            .setMode,
                      )
                    else
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            AccountPill(
                              key: const Key('stats.accountChip.all'),
                              label: l10n.allAccountsPill,
                              selected: filter == const AccountFilter.all(),
                              onTap: () => ref
                                  .read(accountFilterProvider.notifier)
                                  .select(const AccountFilter.all()),
                            ),
                            for (final a in accounts) ...[
                              const SizedBox(width: 8),
                              AccountPill(
                                key: Key('stats.accountChip.${a.id}'),
                                label: a.shortName,
                                selected: filter == AccountFilter.account(a.id),
                                onTap: () => ref
                                    .read(accountFilterProvider.notifier)
                                    .select(AccountFilter.account(a.id)),
                              ),
                            ],
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    switch (tab) {
                      StatsTab.evolution => const EvolutionTab(),
                      StatsTab.categories => const CategoriesTab(),
                      StatsTab.savings => const SavingsTab(),
                      StatsTab.season => const SeasonTab(),
                      StatsTab.trend => const TrendTab(),
                    },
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

/// The two pills that replace the account chips on the savings tab.
class _SavingsModePills extends StatelessWidget {
  const _SavingsModePills({required this.mode, required this.onSelect});

  final SavingsMode mode;
  final ValueChanged<SavingsMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          AccountPill(
            key: const Key('stats.savings.mode.all'),
            label: l10n.allAccountsPill,
            selected: mode == SavingsMode.all,
            onTap: () => onSelect(SavingsMode.all),
          ),
          const SizedBox(width: 8),
          AccountPill(
            key: const Key('stats.savings.mode.savings'),
            label: l10n.statsSavingsModeSavings,
            selected: mode == SavingsMode.savings,
            onTap: () => onSelect(SavingsMode.savings),
          ),
        ],
      ),
    );
  }
}
