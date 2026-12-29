import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bank_links.dart';
import '../../../application/dashboard/account_filter.dart';
import '../../../application/dashboard/shown_period.dart';
import '../../../application/entry.dart';
import '../../../application/operations.dart';
import '../../../application/providers.dart';
import '../../../application/sharing.dart';
import '../../../domain/dashboard/period.dart';
import '../../../domain/forecast/account_filter.dart';
import '../../../domain/model/category.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/account_pill.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/done_by.dart';
import '../../widgets/icon_circle.dart';
import '../../widgets/operation_dialogs.dart';
import '../../widgets/period_sheet.dart';
import '../../widgets/segmented_toggle.dart';
import '../../widgets/shown_label.dart';
import '../../widgets/source_badge.dart';
import '../add/add_screen.dart';

/// Every operation of a period: filter, edit, delete.
class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({super.key, this.onOpenScheduled});

  /// Opens the scheduled payments screen.
  final VoidCallback? onOpenScheduled;

  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen> {
  late Period _period = ref.read(shownPeriodProvider);
  late AccountFilter _account = ref.read(accountFilterProvider);
  OperationType _type = OperationType.all;
  String _query = '';

  static const _types = [
    OperationType.all,
    OperationType.expense,
    OperationType.income,
    OperationType.transfer,
  ];

  Future<void> _pickPeriod() async {
    final picked = await pickPeriod(context, ref, _period);
    if (picked != null) setState(() => _period = picked);
  }

  Future<bool> _confirmDelete(OperationRow row) async {
    final repository = ref.read(transactionRepositoryProvider);
    // A transfer whose other account is on the other phone is deleted there.
    var shared = false;
    if (row.lone) {
      final share = await ref.read(sharingProvider).watchState().first;
      shared = share.accountId == row.transaction.accountId;
      if (!mounted) return false;
      if (shared) {
        showAppToast(
          context,
          AppLocalizations.of(context).sharedLockHint,
          kind: AppToastKind.warning,
        );
        return false;
      }
    }
    if (!await confirmDeleteOperation(context, row.transaction)) return false;
    await deleteTransaction(
      repository: repository,
      id: row.id,
      overrideShared: row.lone,
    );
    // The list drops the row when the data changes.
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final accountNames = {for (final a in accounts) a.id: a.shortName};
    final view = ref
        .watch(
          operationsProvider(
            OperationsFilter(
              period: _period,
              account: _account,
              type: _type,
              query: _query,
            ),
          ),
        )
        .value;

    final upcoming = ref.watch(upcomingOperationsCountProvider(_account)).value;

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            Row(
              children: [
                Tooltip(
                  message: l10n.backTooltip,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      child: Icon(Icons.arrow_back_rounded, color: p.ink),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    l10n.operationsTitle,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ),
                PeriodButton(label: _period.label(locale), onTap: _pickPeriod),
              ],
            ),
            if (upcoming != null && upcoming > 0) ...[
              const SizedBox(height: 8),
              GestureDetector(
                key: const Key('operations.upcoming'),
                behavior: HitTestBehavior.opaque,
                onTap: widget.onOpenScheduled,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Icon(Icons.schedule_rounded, color: p.ink, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.operationsUpcoming(upcoming),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: p.textSecondary),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  AccountPill(
                    key: const Key('operations.account.all'),
                    label: l10n.allAccountsPill,
                    selected: _account == const AccountFilter.all(),
                    onTap: () =>
                        setState(() => _account = const AccountFilter.all()),
                  ),
                  for (final a in accounts) ...[
                    const SizedBox(width: 8),
                    AccountPill(
                      key: Key('operations.account.${a.id}'),
                      label: a.shortName,
                      selected: _account == AccountFilter.account(a.id),
                      onTap: () => setState(
                        () => _account = AccountFilter.account(a.id),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            SegmentedToggle(
              labels: [
                l10n.operationsTypeAll,
                l10n.operationsTypeExpenses,
                l10n.operationsTypeIncome,
                l10n.operationsTypeTransfers,
              ],
              keys: [for (final t in _types) Key('operations.type.${t.name}')],
              selected: _types.indexOf(_type),
              onSelect: (i) => setState(() => _type = _types[i]),
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('operations.search'),
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: l10n.operationsSearchHint,
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: p.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            if (view != null) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.operationsTotalLabel,
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                  ),
                  Text(
                    view.total.format(locale),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
              if (view.days.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Center(
                    child: Text(
                      l10n.operationsEmpty,
                      style: TextStyle(color: p.textSecondary),
                    ),
                  ),
                ),
              for (final day in view.days) ...[
                _DayHeader(day: day),
                for (final row in day.rows)
                  _OperationTile(
                    row: row,
                    categories: categories,
                    accountNames: accountNames,
                    confirmDelete: () => _confirmDelete(row),
                  ),
              ],
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
                child: Text(
                  l10n.operationsLegend,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.45,
                    color: p.textSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DayHeader extends ConsumerWidget {
  const _DayHeader({required this.day});

  final OperationDay day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final now = ref.watch(clockProvider).now();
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
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: p.ink,
              ),
            ),
          ),
          if (day.expenses.cents > 0)
            Text(
              day.expenses.format(locale),
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _OperationTile extends ConsumerWidget {
  const _OperationTile({
    required this.row,
    required this.categories,
    required this.accountNames,
    required this.confirmDelete,
  });

  final OperationRow row;
  final List<Category> categories;
  final Map<String, String> accountNames;
  final Future<bool> Function() confirmDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final t = row.transaction;
    final status = ref.watch(bankStatusLookupProvider)(t);
    final isTransfer = t.transferId != null;
    final category = categories.where((c) => c.id == t.categoryId).firstOrNull;
    final account = accountNames[t.accountId] ?? '';
    final title = !isTransfer
        ? t.label
        : !row.lone
        ? '$account → ${accountNames[row.toAccountId] ?? ''}'
        : t.amount.cents < 0
        ? '$account →'
        : '→ $account';
    final subtitle = isTransfer
        ? shownLabel(AppLocalizations.of(context), t.label)
        : '${category?.name ?? ''} · $account';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Dismissible(
          key: Key('operations.row.${row.id}'),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => confirmDelete(),
          background: Container(
            color: p.negative,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            child: Icon(Icons.delete_rounded, color: p.card),
          ),
          child: Material(
            color: p.card,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => AddScreen(editing: t)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    DoneByBadge(
                      personId: t.personId,
                      child: IconCircle(
                        icon: category == null
                            ? Icons.swap_horiz_rounded
                            : categoryIcon(category.iconId),
                        color: category == null
                            ? p.a3
                            : p.resolve(category.colorRef),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: p.ink,
                            ),
                          ),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 12,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          isTransfer
                              ? t.amount.abs().format(locale)
                              : t.amount.format(locale, signed: true),
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: !isTransfer && t.amount.cents > 0
                                ? p.positive
                                : p.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        SourceBadge(source: t.source, status: status),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
