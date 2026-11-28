import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/dashboard/month_summary.dart';
import '../../../application/dashboard/shown_month.dart';
import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../domain/forecast/account_filter.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/section_header.dart';
import 'month_card.dart';
import 'summary_sections.dart';

/// The home tab: the month's spending at a glance (read-only month for now).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.onOpenSettings});

  /// Opens the settings screen (navigation is the shell's job).
  final VoidCallback? onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(accountFilterProvider);
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final summary = ref.watch(monthSummaryProvider(filter)).value;
    final now = ref.watch(shownMonthProvider);
    final monthName = DateFormat.MMMM(locale).format(now);
    final monthLabel = _monthLabel(locale, now);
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
                  _MonthButton(
                    label: monthLabel,
                    onTap: () => _pickMonth(context, ref, now),
                  ),
                  const Spacer(),
                  _RoundButton(
                    icon: Icons.sync_rounded,
                    tooltip: l10n.navSync,
                    color: p.card,
                  ),
                  const SizedBox(width: 10),
                  _RoundButton(
                    icon: Icons.settings_rounded,
                    tooltip: l10n.settingsTooltip,
                    color: p.a3,
                    onTap: onOpenSettings,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 190),
                  child: Text(
                    l10n.monthSpendingTitle,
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
                    _AccountPill(
                      label: l10n.allAccountsPill,
                      selected: filter == const AccountFilter.all(),
                      onTap: () => ref
                          .read(accountFilterProvider.notifier)
                          .select(const AccountFilter.all()),
                    ),
                    for (final a in accounts) ...[
                      const SizedBox(width: 8),
                      _AccountPill(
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
                MonthCard(summary: summary, monthName: monthName),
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
                SectionHeader(title: l10n.latestOperationsTitle),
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

Future<void> _pickMonth(
  BuildContext context,
  WidgetRef ref,
  DateTime shown,
) async {
  final months = await ref.read(selectableMonthsProvider.future);
  if (!context.mounted) return;
  final picked = await showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MonthPickerSheet(months: months, shown: shown),
  );
  if (picked != null) ref.read(shownMonthProvider.notifier).select(picked);
}

String _monthLabel(String locale, DateTime month) =>
    toBeginningOfSentenceCase(DateFormat.yMMMM(locale).format(month), locale);

class _MonthPickerSheet extends StatelessWidget {
  const _MonthPickerSheet({required this.months, required this.shown});

  final List<DateTime> months;
  final DateTime shown;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final m in months)
            ListTile(
              key: Key('home.monthPicker.${DateFormat('yyyy-MM').format(m)}'),
              minTileHeight: 48,
              title: Text(_monthLabel(locale, m)),
              selected: m == shown,
              selectedColor: p.ink,
              trailing: m == shown ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.of(context).pop(m),
            ),
        ],
      ),
    );
  }
}

class _MonthButton extends StatelessWidget {
  const _MonthButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: const Key('home.month'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_month_rounded, size: 20, color: p.ink),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: Icon(icon, size: 22, color: context.palette.ink),
        ),
      ),
    );
  }
}

class _AccountPill extends StatelessWidget {
  const _AccountPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: selected ? p.ink : p.card,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: selected ? p.card : p.ink,
            ),
          ),
        ),
      ),
    );
  }
}
