import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bank_links.dart';
import '../../../application/entry.dart';
import '../../../application/providers.dart';
import '../../../domain/forecast/account_filter.dart';
import '../../../domain/model/account.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/operation_dialogs.dart';

/// Opens the sheet that deletes the bank history over a period, for
/// [account]. Toasts are shown on [toastContext], which outlives the sheet.
void showPurgeSheet(
  BuildContext toastContext, {
  required AccountFilter account,
}) {
  showModalBottomSheet<void>(
    context: toastContext,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => PurgeSheet(account: account, toastContext: toastContext),
  );
}

class PurgeSheet extends ConsumerStatefulWidget {
  const PurgeSheet({
    super.key,
    required this.account,
    required this.toastContext,
  });

  final AccountFilter account;
  final BuildContext toastContext;

  @override
  ConsumerState<PurgeSheet> createState() => _PurgeSheetState();
}

class _PurgeSheetState extends ConsumerState<PurgeSheet> {
  late DateTime _from;
  late DateTime _to;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider).now();
    _to = DateTime(now.year, now.month, now.day);
    _from = DateTime(now.year, now.month);
  }

  String _locale() => Localizations.localeOf(context).languageCode;

  String _accountName(AppLocalizations l10n) {
    final id = widget.account.accountId;
    if (id == null) return l10n.bankPurgeAllAccounts;
    final accounts = ref.read(accountsProvider).value ?? const <Account>[];
    return accounts.where((a) => a.id == id).firstOrNull?.name ?? '';
  }

  Future<void> _pick({required bool from}) async {
    final current = from ? _from : _to;
    final chosen = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(current.year + 1, 12, 31),
    );
    if (chosen == null || !mounted) return;
    final day = DateTime(chosen.year, chosen.month, chosen.day);
    setState(() => from ? _from = day : _to = day);
  }

  Future<void> _ask(BankPeriodSelection selection) async {
    final l10n = AppLocalizations.of(context);
    final fmt = DateFormat.MMMd(_locale());
    final count = selection.transactions.length;
    final ok = await confirmWithBadge(
      context,
      badge: l10n.bankDeleteBadge,
      title: l10n.bankPurgeAskTitle(count),
      message: l10n.bankPurgeAskMessage(
        l10n.bankPurgePeriod(
          fmt.format(_from),
          fmt.format(_to),
          _accountName(l10n),
        ),
        selection.linked,
      ),
      confirmLabel: l10n.bankDeleteConfirm,
      danger: true,
    );
    if (!ok || !mounted) return;
    final undo = await ref.read(deleteBankTransactionsProvider)([
      for (final i in selection.transactions) i.bank.reference,
    ]);
    if (!mounted) return;
    final toastContext = widget.toastContext;
    Navigator.of(context).pop();
    if (!toastContext.mounted) return;
    showAppToast(
      toastContext,
      l10n.bankPurgeToast(count),
      actionLabel: l10n.drawerUndo,
      onAction: undo,
    );
  }

  Widget _dateField(String label, DateTime value, {required bool from}) {
    final p = context.palette;
    return Expanded(
      child: InkWell(
        key: Key('associations.purge.${from ? 'from' : 'to'}'),
        borderRadius: BorderRadius.circular(16),
        onTap: () => _pick(from: from),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat.yMMMd(_locale()).format(value),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final history =
        ref.watch(bankHistoryProvider).value ?? const <BankHistoryItem>[];
    final selection = selectBankPeriod(
      history,
      from: _from,
      to: _to,
      account: widget.account,
    );
    final count = selection.transactions.length;
    return BottomSheetScaffold(
      title: l10n.bankPurgeTitle,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.bankPurgeSubtitle(_accountName(l10n)),
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _dateField(l10n.bankPurgeFrom, _from, from: true),
              const SizedBox(width: 8),
              _dateField(l10n.bankPurgeTo, _to, from: false),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: p.unenteredCircle,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.account_balance_rounded,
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
                        count == 0
                            ? l10n.bankPurgeNone
                            : l10n.bankPurgeCount(count),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        count == 0
                            ? l10n.bankPurgeNoneHint
                            : l10n.bankPurgeBreakdown(
                                selection.linked,
                                selection.unentered,
                              ),
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.bankPurgeNote,
            style: TextStyle(fontSize: 11, height: 1.45, color: p.textMuted),
          ),
          const SizedBox(height: 12),
          FilledButton(
            key: const Key('associations.purge.confirm'),
            onPressed: count == 0 ? null : () => _ask(selection),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: p.danger,
              foregroundColor: Colors.white,
              disabledBackgroundColor: p.danger.withValues(alpha: 0.45),
              disabledForegroundColor: Colors.white,
            ),
            child: Text(
              count == 0 ? l10n.bankDeleteConfirm : l10n.bankPurgeButton(count),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
