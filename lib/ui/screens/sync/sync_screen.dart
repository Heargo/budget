import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/app_log.dart';
import '../../../application/entry.dart';
import '../../../application/providers.dart';
import '../../../application/sync.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/log_entry.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/transaction_source.dart';
import '../../../domain/money.dart';
import '../../../domain/reconciliation/reconciliation.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/pastel_card.dart';
import '../../widgets/round_icon_button.dart';

/// Reconciliation: sync status, items awaiting a decision, learned rules.
class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({super.key, this.onOpenSettings});

  /// Opens the settings screen (navigation is the shell's job).
  final VoidCallback? onOpenSettings;

  @override
  ConsumerState<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends ConsumerState<SyncScreen> {
  bool _running = false;

  Future<void> _sync() async {
    setState(() => _running = true);
    try {
      final result = await ref.read(runSyncProvider)();
      if (mounted) {
        showAppToast(
          context,
          AppLocalizations.of(context).syncImported(result.imported),
        );
      }
    } on Object catch (e) {
      // The use case journals the failure; a bug before it is journaled here.
      if (e is! BudgetError && e is! PlatformException) {
        await ref
            .read(appLogProvider)
            .error(LogCategory.ui, 'Sync button: ${describeError(e)}');
      }
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        showAppToast(context, switch (e) {
          AuthDenied() || KeyInvalidated() => l10n.syncErrorAuthDenied,
          BankAuthExpired() => l10n.syncErrorExpired,
          BankUnavailable() || BankRateLimited() => l10n.syncErrorUnavailable,
          _ => l10n.syncErrorUnexpected,
        }, kind: AppToastKind.warning);
      }
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _resolve(
    ReconciliationItem item,
    ReconciliationDecision decision,
  ) async {
    await ref.read(resolveItemProvider)(item, decision);
    ref.read(resolvedItemsProvider.notifier).add(ResolvedItem(item, decision));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final open = ref.watch(openItemsProvider).value ?? const [];
    final resolved = ref.watch(resolvedItemsProvider);
    final rules = ref.watch(rulesProvider).value ?? const [];
    final lastSync = ref.watch(lastSyncProvider).value;
    final now = ref.watch(clockProvider).now();
    final accounts = {
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        a.id: a,
    };
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        c.id: c,
    };
    final autoMatched = (ref.watch(transactionsProvider).value ?? const [])
        .where((t) => t.source == TransactionSource.matched)
        .length;

    String lastSyncText() {
      if (lastSync == null) return l10n.syncNever;
      final time = DateFormat.Hm(locale).format(lastSync);
      final sameDay =
          lastSync.year == now.year &&
          lastSync.month == now.month &&
          lastSync.day == now.day;
      return sameDay
          ? l10n.syncLastSyncToday(time)
          : l10n.syncLastSyncOn(DateFormat.MMMd(locale).format(lastSync), time);
    }

    Widget counter(String value, String label) => Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: p.bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
            ),
            Text(label, style: TextStyle(fontSize: 12, color: p.textSecondary)),
          ],
        ),
      ),
    );

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 20, 20, navBarClearance(context)),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.syncTitle,
                  style: TextStyle(
                    fontSize: 31,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: open.isEmpty ? p.a2 : p.a3,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  open.isEmpty
                      ? l10n.syncPillDone
                      : l10n.syncPillOpen(open.length),
                  style: TextStyle(fontWeight: FontWeight.w600, color: p.ink),
                ),
              ),
              if (widget.onOpenSettings != null) ...[
                const SizedBox(width: 10),
                RoundIconButton(
                  key: const Key('sync.settings'),
                  icon: Icons.tune_rounded,
                  color: p.a3,
                  tooltip: l10n.settingsTooltip,
                  onTap: widget.onOpenSettings!,
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          PastelCard(
            color: p.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.syncSource,
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
                const SizedBox(height: 4),
                Text(
                  lastSyncText(),
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    counter('$autoMatched', l10n.syncCounterAuto),
                    counter('${open.length}', l10n.syncCounterReview),
                    counter('${rules.length}', l10n.syncCounterRules),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: _running ? null : _sync,
                    style: FilledButton.styleFrom(
                      backgroundColor: p.ink,
                      foregroundColor: p.card,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_running) ...[
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Flexible(
                          child: Text(
                            _running ? l10n.syncRunning : l10n.syncNow,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (final item in open) ...[
            _ItemCard(
              item: item,
              accounts: accounts,
              locale: locale,
              onDecide: (d) => _resolve(item, d),
            ),
            const SizedBox(height: 12),
          ],
          for (final r in resolved) ...[
            Opacity(
              opacity: 0.55,
              child: PastelCard(
                color: p.card,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: p.ink),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _doneText(l10n, locale, r),
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          Text(
            l10n.syncRulesTitle,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 8),
          if (rules.isEmpty)
            Text(l10n.syncRulesEmpty, style: TextStyle(color: p.textSecondary))
          else
            for (final rule in rules)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: PastelCard(
                  color: p.card,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(child: Text(rule.pattern)),
                      Text(
                        categories[rule.categoryId]?.name ?? '',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

String _doneText(AppLocalizations l10n, String locale, ResolvedItem r) {
  final item = r.item;
  return switch (r.decision) {
    ReconciliationDecision.add => l10n.syncDoneAdd,
    ReconciliationDecision.ignore => l10n.syncDoneIgnore,
    ReconciliationDecision.correctToBank => l10n.syncDoneCorrect(
      item is AmountMismatchItem ? item.bank.amount.abs().format(locale) : '',
    ),
    ReconciliationDecision.keepEntry => l10n.syncDoneKeep,
    ReconciliationDecision.link => l10n.syncDoneLink,
    ReconciliationDecision.linkAndLearn => l10n.syncDoneLinkRule,
    ReconciliationDecision.linkAsTransfer => l10n.syncDoneTransfer,
    ReconciliationDecision.separate => l10n.syncDoneSeparate,
    ReconciliationDecision.paidInCash => l10n.syncDoneCash,
    ReconciliationDecision.deleteEntry => l10n.syncDoneDelete,
    ReconciliationDecision.acknowledge => l10n.syncDoneAcknowledge,
  };
}

class _ItemCard extends StatelessWidget {
  const _ItemCard({
    required this.item,
    required this.accounts,
    required this.locale,
    required this.onDecide,
  });

  final ReconciliationItem item;
  final Map<String, Account> accounts;
  final String locale;
  final ValueChanged<ReconciliationDecision> onDecide;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);

    final (kind, color, explanation) = switch (item) {
      NewTransactionItem() => (l10n.syncKindNew, p.a1, l10n.syncExplainNew),
      AmountMismatchItem() => (
        l10n.syncKindMismatch,
        p.a3,
        l10n.syncExplainMismatch,
      ),
      LabelToLinkItem() => (l10n.syncKindLabel, p.a2, l10n.syncExplainLabel),
      InternalTransferItem() => (
        l10n.syncKindTransfer,
        p.a1,
        l10n.syncExplainTransfer,
      ),
      MissingEntryItem() => (
        l10n.syncKindMissing,
        p.a3,
        l10n.syncExplainMissing,
      ),
      BalanceGapItem() => (l10n.syncKindGap, p.a3, l10n.syncExplainGap),
    };

    final (DateTime? date, String accountId) = switch (item) {
      NewTransactionItem(:final bank) ||
      AmountMismatchItem(:final bank) ||
      LabelToLinkItem(:final bank) => (bank.bookingDate, bank.accountId),
      InternalTransferItem(:final outgoing) => (
        outgoing.bookingDate,
        outgoing.accountId,
      ),
      MissingEntryItem(:final manual) => (manual.date, manual.accountId),
      BalanceGapItem(:final accountId) => (null, accountId),
    };
    final accountName = accounts[accountId]?.shortName ?? '';

    Widget line(String tag, String label, Money amount) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          SizedBox(
            width: 72,
            child: Text(
              tag,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(label, overflow: TextOverflow.ellipsis)),
          Text(
            amount.format(locale),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );

    Widget action(String label, ReconciliationDecision d) => OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: p.ink,
      ),
      onPressed: () => onDecide(d),
      child: Text(label),
    );

    final (lines, actions) = switch (item) {
      NewTransactionItem(:final bank) => (
        [line(l10n.syncBank, bank.rawLabel, bank.amount)],
        [
          action(l10n.syncActionAdd, ReconciliationDecision.add),
          action(l10n.syncActionIgnore, ReconciliationDecision.ignore),
        ],
      ),
      AmountMismatchItem(:final bank, :final manual) => (
        [
          line(l10n.syncBank, bank.rawLabel, bank.amount),
          line(l10n.syncEntry, manual.label, manual.amount),
        ],
        [
          action(
            l10n.syncActionCorrect(bank.amount.abs().format(locale)),
            ReconciliationDecision.correctToBank,
          ),
          action(l10n.syncActionKeep, ReconciliationDecision.keepEntry),
        ],
      ),
      LabelToLinkItem(:final bank, :final candidates) => (
        [
          line(l10n.syncBank, bank.rawLabel, bank.amount),
          if (candidates.isNotEmpty)
            line(
              l10n.syncEntry,
              candidates.first.label,
              candidates.first.amount,
            ),
        ],
        [
          action(l10n.syncActionLink, ReconciliationDecision.link),
          action(l10n.syncActionLinkRule, ReconciliationDecision.linkAndLearn),
        ],
      ),
      InternalTransferItem(:final outgoing, :final incoming) => (
        [
          line(l10n.syncBank, outgoing.rawLabel, outgoing.amount),
          line(l10n.syncBank, incoming.rawLabel, incoming.amount),
        ],
        [
          action(
            l10n.syncActionLinkTransfer,
            ReconciliationDecision.linkAsTransfer,
          ),
          action(l10n.syncActionSeparate, ReconciliationDecision.separate),
        ],
      ),
      MissingEntryItem(:final manual) => (
        [line(l10n.syncEntry, manual.label, manual.amount)],
        [
          action(l10n.syncActionCash, ReconciliationDecision.paidInCash),
          action(l10n.syncActionDelete, ReconciliationDecision.deleteEntry),
        ],
      ),
      BalanceGapItem(:final bankBalance, :final appBalance) => (
        [
          line(l10n.syncBank, '', bankBalance),
          line(l10n.syncGapApp, '', appBalance),
        ],
        [
          action(
            l10n.syncActionAcknowledge,
            ReconciliationDecision.acknowledge,
          ),
        ],
      ),
    };

    return PastelCard(
      color: p.card,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  kind,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  date == null
                      ? accountName
                      : '${DateFormat.MMMd(locale).format(date)} · $accountName',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
              ),
            ],
          ),
          ...lines,
          const SizedBox(height: 10),
          Text(
            explanation,
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    );
  }
}
