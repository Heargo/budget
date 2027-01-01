import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../application/people_stats.dart';
import '../../../application/savings.dart';
import '../../../domain/forecast/account_filter.dart';
import '../../../domain/model/account.dart';
import '../../../domain/stats/savings.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';

/// Header pill showing the current filter; opens the contextual sheet.
class StatsFilterButton extends ConsumerWidget {
  const StatsFilterButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final tab = ref.watch(statsTabProvider);
    final isSavings = tab == StatsTab.savings;
    final String title;
    final String choice;
    if (tab == StatsTab.people) {
      title = l10n.statsFilterJointTitle;
      choice = ref.watch(peopleAccountProvider)?.name ?? '';
    } else if (isSavings) {
      title = l10n.statsFilterSavingsTitle;
      choice = ref.watch(savingsModeProvider) == SavingsMode.savings
          ? l10n.statsSavingsModeSavings
          : l10n.allAccountsPill;
    } else {
      title = l10n.statsFilterAccountsTitle;
      final id = ref.watch(accountFilterProvider).accountId;
      final accounts = ref.watch(accountsProvider).value ?? const [];
      choice =
          accounts.where((a) => a.id == id).map((a) => a.name).firstOrNull ??
          l10n.allAccountsPill;
    }
    return Semantics(
      key: const Key('stats.filter'),
      container: true,
      button: true,
      label: l10n.statsFilterSemantics(title, choice),
      excludeSemantics: true,
      child: Material(
        color: p.card.withValues(alpha: 0.12),
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => const _FilterSheet(),
          ),
          child: Container(
            height: 44,
            padding: const EdgeInsets.only(left: 16, right: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    choice,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: p.card,
                    ),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: p.card,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends ConsumerWidget {
  const _FilterSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final tab = ref.watch(statsTabProvider);
    final isSavings = tab == StatsTab.savings;
    final isPeople = tab == StatsTab.people;
    final rows = <Widget>[];
    String? balanceSub(String accountId) {
      final balance = ref.watch(accountBalanceProvider(accountId)).value;
      return balance == null
          ? null
          : l10n.statsFilterBalance(balance.format(locale));
    }

    if (isPeople) {
      final shown = ref.watch(peopleAccountProvider)?.id;
      for (final a in ref.watch(jointAccountsProvider) ?? const <Account>[]) {
        rows.add(
          _FilterRow(
            rowKey: Key('stats.filter.joint.${a.id}'),
            label: a.name,
            sub: balanceSub(a.id),
            selected: a.id == shown,
            onTap: () {
              ref.read(peopleAccountChoiceProvider.notifier).select(a.id);
              Navigator.of(context).pop();
            },
          ),
        );
      }
    } else if (isSavings) {
      final mode = ref.watch(savingsModeProvider);
      void pick(SavingsMode m) {
        ref.read(savingsViewProvider.notifier).setMode(m);
        Navigator.of(context).pop();
      }

      rows
        ..add(
          _FilterRow(
            rowKey: const Key('stats.filter.savings.savings'),
            label: l10n.statsSavingsModeSavings,
            sub: l10n.statsFilterSavingsSavingsSub,
            selected: mode == SavingsMode.savings,
            onTap: () => pick(SavingsMode.savings),
          ),
        )
        ..add(
          _FilterRow(
            rowKey: const Key('stats.filter.savings.all'),
            label: l10n.allAccountsPill,
            sub: l10n.statsFilterSavingsAllSub,
            selected: mode == SavingsMode.all,
            onTap: () => pick(SavingsMode.all),
          ),
        );
    } else {
      final filter = ref.watch(accountFilterProvider);
      final accounts = ref.watch(accountsProvider).value ?? const [];
      void pick(AccountFilter f) {
        ref.read(accountFilterProvider.notifier).select(f);
        Navigator.of(context).pop();
      }

      rows.add(
        _FilterRow(
          rowKey: const Key('stats.filter.account.all'),
          label: l10n.allAccountsPill,
          sub: l10n.statsFilterAllSub,
          selected: filter == const AccountFilter.all(),
          onTap: () => pick(const AccountFilter.all()),
        ),
      );
      for (final a in accounts) {
        rows.add(
          _FilterRow(
            rowKey: Key('stats.filter.account.${a.id}'),
            label: a.name,
            sub: balanceSub(a.id),
            selected: filter == AccountFilter.account(a.id),
            onTap: () => pick(AccountFilter.account(a.id)),
          ),
        );
      }
    }
    return BottomSheetScaffold(
      title: isPeople
          ? l10n.statsFilterJointTitle
          : isSavings
          ? l10n.statsFilterSavingsTitle
          : l10n.statsFilterAccountsTitle,
      child: SingleChildScrollView(
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: p.bg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) Divider(height: 1, thickness: 1, color: p.line),
                rows[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.rowKey,
    required this.label,
    required this.sub,
    required this.selected,
    required this.onTap,
  });

  final Key rowKey;
  final String label;
  final String? sub;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      key: rowKey,
      container: true,
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: p.ink,
                      ),
                    ),
                    if (sub != null)
                      Text(
                        sub!,
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? p.ink : Colors.transparent,
                  border: Border.all(
                    color: selected ? p.ink : p.outline,
                    width: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
