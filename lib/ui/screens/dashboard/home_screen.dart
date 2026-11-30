import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/accounts.dart';
import '../../../application/bank_connection.dart';
import '../../../application/dashboard/account_filter.dart';
import '../../../application/dashboard/balance_visibility.dart';
import '../../../application/dashboard/month_summary.dart';
import '../../../application/dashboard/shown_period.dart';
import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../domain/dashboard/period.dart';
import '../../../domain/forecast/account_filter.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/account_pill.dart';
import '../../widgets/period_sheet.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/section_header.dart';
import 'month_card.dart';
import 'summary_sections.dart';

/// The home tab: the month's spending at a glance (read-only month for now).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    this.onOpenSettings,
    this.onOpenOperations,
    this.onOpenSync,
  });

  /// Opens the sync tab (navigation is the shell's job).
  final VoidCallback? onOpenSync;

  /// Opens the settings screen (navigation is the shell's job).
  final VoidCallback? onOpenSettings;

  /// Opens the operations list (navigation is the shell's job).
  final VoidCallback? onOpenOperations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(accountFilterProvider);
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final summary = ref.watch(monthSummaryProvider(filter)).value;
    final period = ref.watch(shownPeriodProvider);
    final monthName = DateFormat.MMMM(locale).format(period.start);
    final title = switch (period.unit) {
      PeriodUnit.day => l10n.daySpendingTitle,
      PeriodUnit.week => l10n.weekSpendingTitle,
      PeriodUnit.month => l10n.monthSpendingTitle,
      PeriodUnit.year => l10n.yearSpendingTitle,
    };
    final filterId = filter.accountId;
    final balance = filterId == null
        ? ref.watch(accountsTotalProvider)
        : ref.watch(accountBalanceProvider(filterId)).value;
    final balanceLabel = filterId == null
        ? l10n.balanceTile
        : l10n.balanceTileAccount(
            accounts.where((a) => a.id == filterId).firstOrNull?.name ?? '',
          );
    final accountNames = {for (final a in accounts) a.id: a.shortName};

    return ColoredBox(
      key: const Key('app.background'),
      color: p.bg,
      child: SafeArea(
        bottom: false,
        // A short fixed set of sections: built all at once, not lazily.
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, navBarClearance(context)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: PeriodButton(
                        label: period.label(locale),
                        onTap: () => _pickPeriod(context, ref, period),
                      ),
                    ),
                  ),
                  RoundIconButton(
                    key: const Key('home.sync'),
                    icon: Icons.sync_rounded,
                    tooltip: l10n.navSync,
                    color: p.card,
                    onTap: onOpenSync,
                  ),
                  const SizedBox(width: 10),
                  RoundIconButton(
                    key: const Key('home.settings'),
                    icon: Icons.tune_rounded,
                    tooltip: l10n.settingsTooltip,
                    color: p.a3,
                    onTap: onOpenSettings,
                  ),
                ],
              ),
              if (ref.watch(bankExpiryAlertProvider).value ?? false) ...[
                const SizedBox(height: 14),
                _BankExpiryAlert(
                  validUntil: ref.watch(bankValidUntilProvider).value,
                  locale: locale,
                ),
              ],
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 190),
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 31,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    AccountPill(
                      label: l10n.allAccountsPill,
                      selected: filter == const AccountFilter.all(),
                      onTap: () => ref
                          .read(accountFilterProvider.notifier)
                          .select(const AccountFilter.all()),
                    ),
                    for (final a in accounts) ...[
                      const SizedBox(width: 8),
                      AccountPill(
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
              if (summary != null) ...[
                MonthCard(
                  summary: summary,
                  unit: period.unit,
                  monthName: monthName,
                  balanceLabel: balanceLabel,
                  balance: balance,
                  balanceShown: ref.watch(balanceShownProvider),
                  onToggleBalance: () =>
                      ref.read(balanceShownProvider.notifier).toggle(),
                ),
                const SizedBox(height: 26),
                SectionHeader(
                  title: l10n.byCategoryTitle,
                  actionLabel: l10n.seeAll,
                  onAction: () {
                    ref
                        .read(statsTabProvider.notifier)
                        .select(StatsTab.categories);
                    ref.read(mainTabProvider.notifier).select(MainTab.stats);
                  },
                ),
                const SizedBox(height: 8),
                CategoryGrid(items: summary.topCategories),
                if (summary.upcoming.isNotEmpty) ...[
                  const SizedBox(height: 26),
                  SectionHeader(title: l10n.upcomingTitle),
                  const SizedBox(height: 8),
                  UpcomingList(
                    items: summary.upcoming,
                    accountNames: accountNames,
                  ),
                ],
                const SizedBox(height: 26),
                SectionHeader(
                  title: l10n.latestOperationsTitle,
                  actionLabel: l10n.operationsSeeAll,
                  actionKey: const Key('home.operations.all'),
                  onAction: onOpenOperations,
                ),
                const SizedBox(height: 8),
                RecentOperations(
                  items: summary.recent,
                  categories: categories,
                  accountNames: accountNames,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _pickPeriod(
  BuildContext context,
  WidgetRef ref,
  Period shown,
) async {
  final picked = await pickPeriod(context, ref, shown);
  if (picked != null) ref.read(shownPeriodProvider.notifier).select(picked);
}

/// Warns that the bank consent ends soon (or has ended).
class _BankExpiryAlert extends StatelessWidget {
  const _BankExpiryAlert({required this.validUntil, required this.locale});

  final DateTime? validUntil;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final date = validUntil == null
        ? ''
        : DateFormat.yMMMMd(locale).format(validUntil!.toLocal());
    return Container(
      key: const Key('home.bankExpiry'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.a1,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: p.ink),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l10n.homeBankExpiry(date),
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
