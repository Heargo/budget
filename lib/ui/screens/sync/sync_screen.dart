import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/app_log.dart';
import '../../../application/associations.dart';
import '../../../application/balance_gap.dart';
import '../../../application/bank_connection.dart';
import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../application/providers.dart';
import '../../../application/sync.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/log_entry.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/model/transaction_source.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/joint_card.dart';
import '../../widgets/pastel_card.dart';
import '../../widgets/round_icon_button.dart';
import 'balance_gap_card.dart';

/// Reconciliation: sync status, items awaiting a decision, learned rules.
class SyncScreen extends ConsumerStatefulWidget {
  const SyncScreen({
    super.key,
    this.onOpenSettings,
    this.onOpenAssociations,
    this.onOpenJoint,
  });

  /// Opens the shared joint account screen.
  final VoidCallback? onOpenJoint;

  /// Opens the Associations screen (the bank history).
  final VoidCallback? onOpenAssociations;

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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final gapCards = ref.watch(balanceGapCardsProvider).value ?? const [];
    final toReview = ref.watch(syncToReviewCountProvider);
    final rules = ref.watch(rulesProvider).value ?? const [];
    final lastSync = ref.watch(lastSyncProvider).value;
    final validUntil = ref.watch(bankValidUntilProvider).value;
    final now = ref.watch(clockProvider).now();
    final accounts = {
      for (final a in ref.watch(accountsProvider).value ?? const <Account>[])
        a.id: a,
    };
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        c.id: c,
    };
    final unenteredAll =
        ref
            .watch(associationsProvider(const AssociationsFilter()))
            .value
            ?.unenteredAll ??
        0;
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
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.bg,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
            ),
            Text(label, style: TextStyle(fontSize: 10, color: p.textSecondary)),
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
              RoundIconButton(
                key: const Key('sync.back'),
                icon: Icons.arrow_back_rounded,
                color: p.card,
                tooltip: l10n.backTooltip,
                onTap: () =>
                    ref.read(mainTabProvider.notifier).select(MainTab.home),
              ),
              const Spacer(),
              Container(
                key: const Key('sync.status'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: toReview == 0 ? p.a2 : p.a3,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  toReview == 0
                      ? l10n.syncPillDone
                      : l10n.syncPillOpen(toReview),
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
          const SizedBox(height: 12),
          Text(
            l10n.syncTitle,
            maxLines: 1,
            style: TextStyle(
              fontSize: 31,
              fontWeight: FontWeight.w700,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 16),
          PastelCard(
            key: const Key('sync.header'),
            color: p.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.a2,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.account_balance_rounded,
                        size: 20,
                        color: p.ink,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.syncHeaderTitle(accounts.length),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            lastSyncText(),
                            style: TextStyle(
                              fontSize: 11,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    counter('$autoMatched', l10n.syncCounterAuto),
                    counter('$unenteredAll', l10n.syncCounterUnentered),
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
                      backgroundColor: p.a2,
                      foregroundColor: p.ink,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_running)
                          const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          const Icon(Icons.sync_rounded, size: 20),
                        const SizedBox(width: 10),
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
                if (validUntil != null) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: Text(
                      l10n.syncAutoLine(
                        DateFormat.yMMMMd(locale).format(validUntil.toLocal()),
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10, color: p.textSecondary),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _AssociationsCard(
            key: const Key('sync.associations'),
            unentered: unenteredAll,
            onTap: widget.onOpenAssociations,
          ),
          JointCard(onTap: widget.onOpenJoint),
          const SizedBox(height: 16),
          for (final card in gapCards) ...[
            BalanceGapCardView(
              card: card,
              account: accounts[card.accountId],
              date: lastSync,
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
            PastelCard(
              color: p.card,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  for (final rule in rules)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              rule.pattern,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: p.textSecondary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: p.a1,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              categories[rule.categoryId]?.name ?? '',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: p.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Entry to the bank history, under the Open banking card.
class _AssociationsCard extends StatelessWidget {
  const _AssociationsCard({
    super.key,
    required this.unentered,
    required this.onTap,
  });

  final int unentered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 68),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.a1,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.link_rounded, size: 20, color: p.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.associationsTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        unentered > 0
                            ? l10n.associationsCardSub(unentered)
                            : l10n.associationsCardAllLinked,
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (unentered > 0) ...[
                  Container(
                    constraints: const BoxConstraints(minWidth: 24),
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.a3,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '$unentered',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Icon(Icons.chevron_right_rounded, size: 18, color: p.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
