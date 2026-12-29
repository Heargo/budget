import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bank_links.dart';
import '../../../application/entry.dart';
import '../../../application/providers.dart';
import '../../../application/sync.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/operations/operations_list.dart' show normalizeSearch;
import '../../../domain/reconciliation/reconciliation.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/operation_dialogs.dart';
import 'associate_drawer_logic.dart';

/// Opens the drawer that links, picks or adds an operation for [item].
/// Toasts are shown on [toastContext], which outlives the drawer.
void showAssociateDrawer(BuildContext toastContext, BankHistoryItem item) {
  showModalBottomSheet<void>(
    context: toastContext,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(toastContext).height * 0.9,
    ),
    builder: (_) => AssociateDrawer(item: item, toastContext: toastContext),
  );
}

class AssociateDrawer extends ConsumerStatefulWidget {
  const AssociateDrawer({
    super.key,
    required this.item,
    required this.toastContext,
  });

  final BankHistoryItem item;
  final BuildContext toastContext;

  @override
  ConsumerState<AssociateDrawer> createState() => _AssociateDrawerState();
}

class _AssociateDrawerState extends ConsumerState<AssociateDrawer> {
  bool _picking = false;
  String _query = '';
  final _nearestKey = GlobalKey();

  BankTransaction get _bank => widget.item.bank;

  String _locale() => Localizations.localeOf(context).languageCode;

  String _dayText(DateTime d) {
    final l10n = AppLocalizations.of(context);
    final now = ref.read(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    if (day == today) return l10n.dateToday;
    if (day == DateTime(today.year, today.month, today.day - 1)) {
      return l10n.dateYesterday;
    }
    return DateFormat.MMMd(_locale()).format(day);
  }

  String _shiftText(DateTime entryDate) {
    final l10n = AppLocalizations.of(context);
    final shift = dayShift(entryDate, _bank.bookingDate);
    if (shift == 0) return l10n.drawerShiftSame;
    return l10n.drawerShiftDays(shift > 0 ? '+$shift' : '−${shift.abs()}');
  }

  void _showPick() {
    setState(() => _picking = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _nearestKey.currentContext;
      if (ctx != null) Scrollable.ensureVisible(ctx);
    });
  }

  Future<void> _close(String message, Undo undo) async {
    final l10n = AppLocalizations.of(context);
    final toastContext = widget.toastContext;
    Navigator.of(context).pop();
    if (!toastContext.mounted) return;
    showAppToast(
      toastContext,
      message,
      actionLabel: l10n.drawerUndo,
      onAction: undo,
    );
  }

  Future<void> _link(Transaction entry) async {
    final l10n = AppLocalizations.of(context);
    final locale = _locale();
    final correct = entry.amount != _bank.amount;
    if (correct) {
      final ok = await confirmWithBadge(
        context,
        badge: l10n.drawerMismatchBadge,
        title: l10n.drawerMismatchTitle,
        message: l10n.drawerMismatchBody(
          entry.label,
          entry.amount.format(locale),
          _bank.amount.format(locale),
          (_bank.amount - entry.amount).format(locale, signed: true),
        ),
        confirmLabel: l10n.drawerMismatchConfirm,
      );
      if (!ok || !mounted) return;
    }
    final replaced =
        entry.bankReference != null && entry.bankReference != _bank.reference;
    final Undo undo;
    try {
      undo = await ref.read(linkBankTransactionProvider)(
        _bank.reference,
        entry.id,
        correctAmount: correct,
      );
    } on LockedTransfer {
      if (!mounted) return;
      final toastContext = widget.toastContext;
      Navigator.of(context).pop();
      if (!toastContext.mounted) return;
      showAppToast(
        toastContext,
        l10n.sharedLockHint,
        kind: AppToastKind.warning,
      );
      return;
    }
    if (!mounted) return;
    final message = StringBuffer(l10n.drawerToastLinked(entry.label));
    if (correct) {
      message.write(l10n.drawerToastCorrected(_bank.amount.format(locale)));
    }
    if (replaced) message.write(l10n.drawerToastReplaced);
    await _close('$message', undo);
  }

  Future<void> _unlink(Transaction entry) async {
    final l10n = AppLocalizations.of(context);
    final undo = await ref.read(unlinkBankTransactionProvider)(_bank.reference);
    if (!mounted) return;
    await _close(l10n.drawerToastUnlinked(entry.label), undo);
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final locale = _locale();
    final linked = widget.item.entry;
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    final account = accounts.where((a) => a.id == _bank.accountId);
    final ok = await confirmWithBadge(
      context,
      badge: l10n.bankDeleteBadge,
      title: l10n.bankDeleteTitle,
      summary: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.unenteredCircle,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.account_balance_rounded, size: 17, color: p.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _bank.rawLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${_dayText(_bank.bookingDate)} · '
                  '${account.firstOrNull?.shortName ?? ''}',
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _bank.amount.format(locale, signed: true),
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _bank.amount.cents > 0 ? p.positive : p.ink,
            ),
          ),
        ],
      ),
      message: linked == null
          ? l10n.bankDeleteMessage
          : l10n.bankDeleteMessageLinked(linked.label),
      confirmLabel: l10n.bankDeleteConfirm,
      danger: true,
    );
    if (!ok || !mounted) return;
    final undo = await ref.read(deleteBankTransactionsProvider)([
      _bank.reference,
    ]);
    if (!mounted) return;
    await _close(l10n.bankDeleteToast, undo);
  }

  Future<void> _add(ProposedCategory proposed) async {
    final l10n = AppLocalizations.of(context);
    final undo = await ref.read(addFromBankProvider)(_bank.reference);
    if (!mounted) return;
    await _close(
      l10n.drawerToastAdded(
        normalizeLabel(_bank.rawLabel),
        proposed.category?.name ?? '',
      ),
      undo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return BottomSheetScaffold(
      key: const Key('associations.drawer'),
      title: _picking ? l10n.drawerChoose : l10n.associationsDrawerTitle,
      leading: _picking
          ? IconButton(
              key: const Key('associations.drawer.back'),
              tooltip: l10n.drawerBack,
              onPressed: () => setState(() => _picking = false),
              icon: Icon(Icons.chevron_left_rounded, color: p.ink),
            )
          : null,
      child: _picking ? _pickView(context) : _optionsView(context),
    );
  }

  Widget _bankBlock(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = _locale();
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final account = accounts.where((a) => a.id == _bank.accountId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Text(
              l10n.drawerBankTag,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: p.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _bank.rawLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  l10n.drawerBankMeta(
                    _dayText(_bank.bookingDate),
                    account.firstOrNull?.name ?? '',
                    _bank.reference,
                  ),
                  style: TextStyle(fontSize: 10, color: p.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _bank.amount.format(locale),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _linkedBlock(BuildContext context, Transaction entry) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = _locale();
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final account = accounts.where((a) => a.id == entry.accountId);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.soft,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 60,
            child: Row(
              children: [
                Icon(Icons.link_rounded, size: 12, color: p.textMuted),
                const SizedBox(width: 4),
                Text(
                  l10n.drawerLinkedTag,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  l10n.drawerLinkedMeta(
                    _dayText(entry.date),
                    _shiftText(entry.date),
                    account.firstOrNull?.shortName ?? '',
                    entry.amount.format(locale),
                  ),
                  style: TextStyle(fontSize: 10, color: p.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            key: const Key('associations.drawer.unlink'),
            onPressed: () => _unlink(entry),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: p.ink,
              backgroundColor: p.card,
              side: BorderSide(color: p.outline),
            ),
            child: Text(
              l10n.drawerUnlink,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _option({
    required Key key,
    required Color background,
    required Color iconBackground,
    required Widget icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
    Color? border,
    bool trailing = false,
  }) {
    final p = context.palette;
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: border == null ? BorderSide.none : BorderSide(color: border),
        ),
        child: InkWell(
          key: key,
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: iconBackground,
                      shape: BoxShape.circle,
                    ),
                    child: icon,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.35,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (trailing)
                    Icon(Icons.chevron_right_rounded, size: 18, color: p.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionsView(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = _locale();
    final entries =
        ref.watch(transactionsProvider).value ?? const <Transaction>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final rules = ref.watch(rulesProvider).value ?? const <LearnedRule>[];
    final linked = widget.item.entry;
    final auto = autoLink(
      _bank,
      entries.where((e) => e.accountId == _bank.accountId),
    );
    final candidate = auto.candidate;
    final autoSub = switch (auto.kind) {
      AutoLinkKind.candidate when candidate != null =>
        l10n.drawerAutoSub(
              candidate.label,
              _dayText(candidate.date),
              _shiftText(candidate.date),
              candidate.amount.format(locale),
            ) +
            (auto.linkedElsewhere ? l10n.drawerAutoElsewhere : ''),
      AutoLinkKind.alreadyLinked => l10n.drawerAutoDone,
      _ => l10n.drawerAutoNone,
    };
    final proposed = proposedCategoryFor(_bank, rules, categories);
    final origin = proposed.origin == CategoryOrigin.rule
        ? l10n.drawerOriginRule(proposed.pattern ?? '')
        : l10n.drawerOriginFallback;
    final addSub = linked != null
        ? l10n.drawerAddLinked
        : l10n.drawerAddSub(
            proposed.category?.name ?? '',
            origin,
            _bank.amount.format(locale),
            _dayText(_bank.bookingDate),
          );
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _bankBlock(context),
          if (linked != null) ...[
            const SizedBox(height: 12),
            _linkedBlock(context, linked),
          ],
          const SizedBox(height: 12),
          _option(
            key: const Key('associations.drawer.auto'),
            background: p.a2,
            iconBackground: p.ink,
            icon: const Icon(
              Icons.auto_awesome_rounded,
              size: 18,
              color: Colors.white,
            ),
            title: l10n.drawerAuto,
            subtitle: autoSub,
            onTap: auto.kind == AutoLinkKind.candidate && candidate != null
                ? () => _link(candidate)
                : null,
          ),
          const SizedBox(height: 10),
          _option(
            key: const Key('associations.drawer.choose'),
            background: p.card,
            border: p.outline,
            iconBackground: p.bg,
            icon: Icon(
              Icons.format_list_bulleted_rounded,
              size: 18,
              color: p.ink,
            ),
            title: l10n.drawerChoose,
            subtitle: l10n.drawerChooseSub,
            trailing: true,
            onTap: _showPick,
          ),
          const SizedBox(height: 10),
          _option(
            key: const Key('associations.drawer.add'),
            background: p.card,
            border: p.outline,
            iconBackground: p.bg,
            icon: Icon(Icons.add_rounded, size: 18, color: p.ink),
            title: l10n.drawerAdd,
            subtitle: addSub,
            onTap: linked != null ? null : () => _add(proposed),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.drawerNote,
            style: TextStyle(fontSize: 11, height: 1.45, color: p.textMuted),
          ),
          TextButton.icon(
            key: const Key('associations.drawer.delete'),
            onPressed: _delete,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 48),
              foregroundColor: p.danger,
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: Text(
              l10n.bankDeleteButton,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickView(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = _locale();
    final entries =
        ref.watch(transactionsProvider).value ?? const <Transaction>[];
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        c.id: c,
    };
    final accounts = {
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        a.id: a.shortName,
    };
    final history =
        ref.watch(bankHistoryProvider).value ?? const <BankHistoryItem>[];
    final query = normalizeSearch(_query.trim());
    final all = buildPickList(
      bank: _bank,
      entries: entries,
      bankTransactions: [for (final h in history) h.bank],
    );
    final days = [
      for (final d in all.days)
        PickDay(
          day: d.day,
          rows: [
            for (final r in d.rows)
              if (query.isEmpty ||
                  normalizeSearch(
                    '${r.entry.label} ${categories[r.entry.categoryId]?.name ?? ''}',
                  ).contains(query))
                r,
          ],
        ),
    ].where((d) => d.rows.isNotEmpty).toList();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _bankBlock(context),
        const SizedBox(height: 12),
        TextField(
          key: const Key('associations.drawer.search'),
          onChanged: (v) => setState(() => _query = v),
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            hintText: l10n.drawerSearchHint,
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 18,
              color: p.textSecondary,
            ),
            filled: true,
            fillColor: p.bg,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final d in days) ...[
                  Padding(
                    key: d.day == all.nearestDay ? _nearestKey : null,
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 4),
                    child: Text(
                      _dayText(d.day),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: p.bg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      children: [
                        for (final r in d.rows)
                          _pickRow(
                            context,
                            r,
                            category: categories[r.entry.categoryId],
                            account: accounts[r.entry.accountId] ?? '',
                            locale: locale,
                          ),
                      ],
                    ),
                  ),
                ],
                if (days.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      l10n.drawerPickEmpty,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.drawerPickNote,
          style: TextStyle(fontSize: 11, height: 1.45, color: p.textMuted),
        ),
      ],
    );
  }

  Widget _pickRow(
    BuildContext context,
    PickRow r, {
    required Category? category,
    required String account,
    required String locale,
  }) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final entry = r.entry;
    final sub = r.linkedHere
        ? '$account · ${l10n.drawerLinkedHere}'
        : r.linkedBankLabel != null
        ? '$account · ${l10n.drawerLinkedToBank(r.linkedBankLabel!)}'
        : account;
    return InkWell(
      key: Key('associations.drawer.pick.${entry.id}'),
      onTap: () => _link(entry),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: category == null ? p.a3 : p.resolve(category.colorRef),
                shape: BoxShape.circle,
              ),
              child: Icon(
                category == null
                    ? Icons.swap_horiz_rounded
                    : categoryIcon(category.iconId),
                size: 15,
                color: p.ink,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    sub,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  entry.amount.format(locale, signed: true),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: entry.amount.cents > 0 ? p.positive : p.ink,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (r.sameAmount)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: p.a2,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          l10n.drawerSameAmount,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                      ),
                    if (r.linked) ...[
                      if (r.sameAmount) const SizedBox(width: 4),
                      Icon(Icons.link_rounded, size: 13, color: p.iconMuted),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
