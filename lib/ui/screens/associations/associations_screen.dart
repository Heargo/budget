import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/associations.dart';
import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../application/providers.dart';
import '../../../domain/forecast/account_filter.dart';
import '../../../domain/model/category.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/account_pill.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/round_icon_button.dart';
import '../../widgets/segmented_toggle.dart';
import 'associate_drawer.dart';
import 'purge_sheet.dart';

/// The bank history: every stored bank transaction, linked or not to an
/// operation of the app. Lives in the Synchro tab.
class AssociationsScreen extends ConsumerStatefulWidget {
  const AssociationsScreen({super.key});

  @override
  ConsumerState<AssociationsScreen> createState() => _AssociationsScreenState();
}

class _AssociationsScreenState extends ConsumerState<AssociationsScreen> {
  static const _statuses = [
    AssociationStatus.all,
    AssociationStatus.unentered,
    AssociationStatus.linked,
  ];

  AssociationStatus _status = AssociationStatus.all;
  AccountFilter _account = const AccountFilter.all();
  String _query = '';

  // Kept while a new filter loads, so the list does not blink.
  AssociationsView? _last;

  String _lastSyncText(
    AppLocalizations l10n,
    String locale,
    DateTime? lastSync,
    DateTime now,
  ) {
    if (lastSync == null) return l10n.associationsNever;
    final time = DateFormat.Hm(locale).format(lastSync);
    final sameDay =
        lastSync.year == now.year &&
        lastSync.month == now.month &&
        lastSync.day == now.day;
    return sameDay
        ? l10n.associationsWhenToday(time)
        : l10n.associationsWhenOn(
            DateFormat.MMMd(locale).format(lastSync),
            time,
          );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        c.id: c,
    };
    final accountNames = {for (final a in accounts) a.id: a.shortName};
    final now = ref.watch(clockProvider).now();
    final view =
        ref
            .watch(
              associationsProvider(
                AssociationsFilter(
                  status: _status,
                  account: _account,
                  query: _query,
                ),
              ),
            )
            .value ??
        _last;
    _last = view;

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 22, 20, navBarClearance(context)),
        children: [
          Row(
            children: [
              RoundIconButton(
                key: const Key('associations.back'),
                icon: Icons.chevron_left_rounded,
                color: p.card,
                tooltip: l10n.backTooltip,
                onTap: ref.read(associationsOpenProvider.notifier).close,
              ),
              const Spacer(),
              if (view != null) ...[
                Container(
                  key: const Key('associations.status'),
                  height: 32,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: view.unentered > 0 ? p.a3 : p.a2,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    view.unentered > 0
                        ? l10n.associationsPillOpen(view.unentered)
                        : l10n.associationsPillDone,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 8),
              RoundIconButton(
                key: const Key('associations.purge'),
                icon: Icons.delete_outline_rounded,
                color: p.card,
                tooltip: l10n.bankPurgeTooltip,
                onTap: () => showPurgeSheet(context, account: _account),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            l10n.associationsTitle,
            style: TextStyle(
              fontSize: 31,
              height: 1.12,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 2),
          if (view != null)
            Text(
              l10n.associationsSubtitle(
                _lastSyncText(l10n, locale, view.lastSync, now),
              ),
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
          const SizedBox(height: 14),
          TextField(
            key: const Key('associations.search'),
            onChanged: (v) => setState(() => _query = v),
            style: const TextStyle(fontSize: 13),
            decoration: InputDecoration(
              hintText: l10n.associationsSearchHint,
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 18,
                color: p.textSecondary,
              ),
              filled: true,
              fillColor: p.card,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(24),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          SegmentedToggle(
            labels: [
              l10n.associationsFilterAll,
              l10n.associationsFilterUnentered,
              l10n.associationsFilterLinked,
            ],
            keys: [
              for (final s in _statuses) Key('associations.status.${s.name}'),
            ],
            selected: _statuses.indexOf(_status),
            onSelect: (i) => setState(() => _status = _statuses[i]),
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                AccountPill(
                  key: const Key('associations.account.all'),
                  label: l10n.allAccountsPill,
                  selected: _account == const AccountFilter.all(),
                  onTap: () =>
                      setState(() => _account = const AccountFilter.all()),
                ),
                for (final a in accounts) ...[
                  const SizedBox(width: 8),
                  AccountPill(
                    key: Key('associations.account.${a.id}'),
                    label: a.shortName,
                    selected: _account == AccountFilter.account(a.id),
                    onTap: () =>
                        setState(() => _account = AccountFilter.account(a.id)),
                  ),
                ],
              ],
            ),
          ),
          if (view != null) ...[
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    l10n.associationsCount(view.shown),
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                  Text(
                    l10n.associationsLinkedCount(view.linked, view.total),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            for (final day in view.days) ...[
              const SizedBox(height: 14),
              _DayHeader(day: day, now: now),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < day.rows.length; i++)
                      _BankRow(
                        item: day.rows[i],
                        last: i == day.rows.length - 1,
                        accountName:
                            accountNames[day.rows[i].bank.accountId] ?? '',
                        category: categories[day.rows[i].entry?.categoryId],
                        onTap: () => showAssociateDrawer(context, day.rows[i]),
                      ),
                  ],
                ),
              ),
            ],
            if (view.days.isEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 28,
                ),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(
                  _status == AssociationStatus.unentered
                      ? l10n.associationsEmptyUnentered
                      : l10n.associationsEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l10n.associationsHelp,
              style: TextStyle(fontSize: 11, height: 1.45, color: p.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day, required this.now});

  final AssociationDay day;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final today = DateTime(now.year, now.month, now.day);
    final label = day.day == today
        ? l10n.dateToday
        : day.day == DateTime(today.year, today.month, today.day - 1)
        ? l10n.dateYesterday
        : toBeginningOfSentenceCase(
            DateFormat.MMMEd(locale).format(day.day),
            locale,
          );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          if (day.debits.cents != 0)
            Text(
              day.debits.format(locale),
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _BankRow extends StatelessWidget {
  const _BankRow({
    required this.item,
    required this.last,
    required this.accountName,
    required this.category,
    required this.onTap,
  });

  final BankHistoryItem item;
  final bool last;
  final String accountName;
  final Category? category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final bank = item.bank;
    final entry = item.entry;
    final category = this.category;
    return InkWell(
      key: Key('associations.row.${bank.reference}'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: last ? null : Border(bottom: BorderSide(color: p.line)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: entry == null
                    ? p.unenteredCircle
                    : category == null
                    ? p.a3
                    : p.resolve(category.colorRef),
                shape: BoxShape.circle,
              ),
              child: Icon(
                entry == null
                    ? Icons.account_balance_rounded
                    : category == null
                    ? Icons.swap_horiz_rounded
                    : categoryIcon(category.iconId),
                size: 17,
                color: p.ink,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bank.rawLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$accountName · ${entry?.label ?? l10n.associationsNotEntered}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  bank.amount.format(locale, signed: true),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: bank.amount.cents > 0 ? p.positive : p.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  container: true,
                  label: entry == null
                      ? l10n.associationsNotEnteredLabel
                      : l10n.associationsLinkedTo(entry.label),
                  child: SizedBox(
                    height: 18,
                    child: Icon(
                      entry == null
                          ? Icons.add_circle_outline_rounded
                          : Icons.link_rounded,
                      size: 14,
                      color: entry == null ? p.unentered : p.iconMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
