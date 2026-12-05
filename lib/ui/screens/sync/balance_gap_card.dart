import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/balance_gap.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/pastel_card.dart';

/// The Balance gap card of one account: counters, both balances, what to do.
class BalanceGapCardView extends ConsumerWidget {
  const BalanceGapCardView({
    super.key,
    required this.card,
    required this.account,
    required this.date,
  });

  final BalanceGapCard card;
  final Account? account;

  /// The day of the bank balance (the last sync).
  final DateTime? date;

  String get _base => 'sync.gap.${card.accountId}';

  Future<void> _fix(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final amount = -card.gap;
    final category = ref.read(adjustmentCategoryProvider(amount));
    final accountName = account?.shortName ?? '';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => _AdjustDialog(
        card: card,
        accountName: accountName,
        category: category,
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final undo = await ref.read(adjustBalanceGapProvider)(
      card.accountId,
      label: l10n.gapAdjustLabel,
    );
    if (!context.mounted) return;
    showAppToast(
      context,
      l10n.syncAdjustToast(
        amount.format(locale, signed: true),
        category?.name ?? '',
      ),
      actionLabel: l10n.drawerUndo,
      onAction: undo,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final gap = card.gap;
    final adjustment = card.adjustment;

    Widget tile(
      String key,
      IconData icon,
      Color color,
      String label,
      int count,
      String hint,
    ) => Expanded(
      child: Semantics(
        key: Key('$_base.$key'),
        container: true,
        label: '$label $count : $hint',
        child: ExcludeSemantics(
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
                Icon(icon, size: 16, color: color),
                const SizedBox(height: 4),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(fontSize: 10, color: p.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Widget line(String tag, String label, Money amount) => Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              tag,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(label)),
          Text(
            amount.format(locale),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );

    final explanation = gap.cents == 0
        ? l10n.syncGapEqual
        : gap.cents > 0
        ? l10n.syncGapMore(gap.abs().format(locale))
        : l10n.syncGapLess(gap.abs().format(locale));

    return PastelCard(
      key: Key(_base),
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
                  color: p.a3,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  l10n.syncKindGap,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  [
                    if (date != null) DateFormat.MMMd(locale).format(date!),
                    account?.shortName ?? '',
                  ].join(' · '),
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              tile(
                'pending',
                bankPendingIcon,
                p.ink,
                l10n.syncGapPending,
                card.pending,
                l10n.syncGapPendingHint(card.pending),
              ),
              tile(
                'absent',
                bankAbsentIcon,
                p.negative,
                l10n.syncGapAbsent,
                card.absent,
                l10n.syncGapAbsentHint(card.absent),
              ),
              tile(
                'unentered',
                bankUnenteredIcon,
                p.unentered,
                l10n.syncGapUnentered,
                card.unentered,
                l10n.syncGapUnenteredHint(card.unentered),
              ),
            ],
          ),
          const SizedBox(height: 6),
          line(l10n.syncBank, l10n.syncGapBankLabel, card.bankBalance),
          line(l10n.syncEntry, l10n.syncGapApp, card.appBalance),
          const SizedBox(height: 10),
          Text(
            explanation,
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
          if (adjustment != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.check_circle_rounded, color: p.ink),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l10n.syncGapFixed(adjustment.format(locale)),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ] else if (gap.cents != 0) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton(
                key: Key('$_base.open'),
                style: FilledButton.styleFrom(
                  backgroundColor: p.ink,
                  foregroundColor: p.card,
                ),
                onPressed: () => _fix(context, ref),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(l10n.syncActionFixGap),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Confirms the operation that aligns the account on the bank.
class _AdjustDialog extends StatelessWidget {
  const _AdjustDialog({
    required this.card,
    required this.accountName,
    required this.category,
  });

  final BalanceGapCard card;
  final String accountName;
  final Category? category;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final amount = -card.gap;
    final remaining = card.unentered + card.absent + card.pending;
    final body = StringBuffer(
      l10n.syncAdjustBody(accountName, card.bankBalance.format(locale)),
    );
    if (remaining > 0) {
      body
        ..write(' ')
        ..write(
          l10n.syncAdjustRemaining(card.unentered, card.absent, card.pending),
        );
    }
    return AlertDialog(
      backgroundColor: p.card,
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: p.a3,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                l10n.syncAdjustPill,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.syncAdjustTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: p.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: switch (category) {
                        final c? => p.resolve(c.colorRef),
                        null => p.line,
                      },
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      categoryIcon(category?.iconId ?? ''),
                      size: 18,
                      color: p.ink,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.gapAdjustLabel,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          l10n.syncAdjustSub(category?.name ?? '', accountName),
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    amount.format(locale, signed: true),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              body.toString(),
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.cancelButton),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: p.ink,
            foregroundColor: p.card,
          ),
          child: Text(l10n.syncAdjustConfirm),
        ),
      ],
    );
  }
}
