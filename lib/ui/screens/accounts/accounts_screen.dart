import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/accounts.dart';
import '../../../application/categories.dart' show useCaseRefProvider;
import '../../../application/entry.dart';
import '../../../application/navigation.dart';
import '../../../application/sharing.dart';
import '../../../domain/model/account.dart';
import '../../../l10n/app_localizations.dart';
import '../../shell.dart';
import '../../theme/palettes.dart';
import '../../widgets/dashed_border_painter.dart';
import '../../widgets/joint_labels.dart';
import '../../widgets/reorder_rows.dart';
import '../../widgets/round_icon_button.dart';
import '../add/add_screen.dart';
import 'account_sheet.dart';
import 'balance_forecast_card.dart';
import 'scheduled_section.dart';

/// The Comptes tab: total, one card per account, add button.
class AccountsScreen extends ConsumerStatefulWidget {
  const AccountsScreen({
    super.key,
    this.onOpenScheduled,
    this.onOpenBudget,
    this.onOpenJoint,
  });

  /// Opens the shared joint account screen for one account.
  final ValueChanged<String>? onOpenJoint;

  /// Opens the scheduled payments list (navigation is the shell's job).
  final VoidCallback? onOpenScheduled;

  /// Opens the budget allocation screen (navigation is the shell's job).
  final VoidCallback? onOpenBudget;

  @override
  ConsumerState<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends ConsumerState<AccountsScreen> {
  /// The order being edited; null outside the reorder mode.
  List<Account>? _draft;

  @override
  Widget build(BuildContext context) {
    final onOpenBudget = widget.onOpenBudget;
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final total = ref.watch(accountsTotalProvider);
    final selected = ref.watch(selectedAccountProvider);
    final draft = _draft;
    final selectedAccount = accounts.where((a) => a.id == selected).firstOrNull;
    return SafeArea(
      bottom: false,
      // Not a lazy ListView: every row of the page exists in the tree.
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, navBarClearance(context)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                RoundIconButton(
                  icon: Icons.arrow_back_rounded,
                  color: p.card,
                  tooltip: l10n.backTooltip,
                  onTap: () =>
                      ref.read(mainTabProvider.notifier).select(MainTab.home),
                ),
                const Spacer(),
                _TransferPill(
                  label: l10n.transferButton,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AddScreen(startAsTransfer: true),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.accountsTitle,
                    style: TextStyle(
                      fontSize: 31,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('accounts.reorder'),
                  onPressed: () => _toggleReorder(accounts),
                  child: Text(
                    draft == null ? l10n.reorderButton : l10n.reorderDone,
                    style: TextStyle(color: p.ink),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: p.card,
                borderRadius: BorderRadius.circular(28),
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: p.ink),
                child: Stack(
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                        right: onOpenBudget == null ? 0 : 104,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.accountsTotal(accounts.length),
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            total?.format(locale) ?? '',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: p.a2,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              l10n.syncOkPill,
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
                    if (onOpenBudget != null)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: TextButton.icon(
                          key: const Key('accounts.budget'),
                          onPressed: onOpenBudget,
                          style: TextButton.styleFrom(
                            foregroundColor: p.ink,
                            side: BorderSide(color: p.outline),
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          icon: const Icon(Icons.pie_chart_rounded, size: 18),
                          label: Text(l10n.accountsBudgetButton),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            if (draft != null)
              ReorderRows<Account>(
                items: draft,
                idOf: (a) => a.id,
                rowBuilder: (context, a) => _AccountCard(
                  account: a,
                  selected: a.id == selected,
                  editable: false,
                ),
                onReorder: (next) => setState(() => _draft = next),
              )
            else
              for (final account in accounts) ...[
                _AccountCard(
                  account: account,
                  selected: account.id == selected,
                  onShare: widget.onOpenJoint,
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 4),
            _AddAccountButton(
              label: l10n.addAccountButton,
              onPressed: () =>
                  showAccountSheet(context, onShare: widget.onOpenJoint),
            ),
            if (selectedAccount != null) ...[
              const SizedBox(height: 24),
              BalanceForecastCard(account: selectedAccount),
              const SizedBox(height: 24),
              ScheduledSection(
                account: selectedAccount,
                onSeeAll: widget.onOpenScheduled,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Enters the reorder mode, or saves the draft and leaves it.
  Future<void> _toggleReorder(List<Account> accounts) async {
    final draft = _draft;
    if (draft == null) {
      setState(() => _draft = accounts);
      return;
    }
    await reorderAccounts(ref.read(useCaseRefProvider), [
      for (final a in draft) a.id,
    ]);
    if (mounted) setState(() => _draft = null);
  }
}

class _TransferPill extends StatelessWidget {
  const _TransferPill({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.card,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, size: 18, color: p.ink),
                const SizedBox(width: 4),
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
      ),
    );
  }
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard({
    required this.account,
    required this.selected,
    this.editable = true,
    this.onShare,
  });

  final ValueChanged<String>? onShare;

  final Account account;
  final bool selected;

  /// False while reordering: no tap, long press or edit button.
  final bool editable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final balance = ref.watch(accountBalanceProvider(account.id)).value;
    final share = account.kind == AccountKind.joint
        ? ref.watch(sharingStateProvider).value
        : null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: editable
          ? () => ref.read(selectedAccountProvider.notifier).select(account.id)
          : null,
      onLongPress: editable
          ? () => showAccountSheet(
              context,
              account: account,
              balance: balance,
              onShare: onShare,
            )
          : null,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 13, 8, 13),
        decoration: BoxDecoration(
          color: p.resolve(account.colorRef),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? p.ink : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: p.card, shape: BoxShape.circle),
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
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      Text(
                        account.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: p.ink,
                        ),
                      ),
                      if (account.kind == AccountKind.savings)
                        _KindBadge(
                          key: Key('accounts.card.${account.id}.savings'),
                          label: AppLocalizations.of(context)
                              .accountKindSavings,
                        ),
                      if (account.kind == AccountKind.joint)
                        _KindBadge(
                          key: Key('accounts.card.${account.id}.joint'),
                          label: AppLocalizations.of(context).accountKindJoint,
                        ),
                    ],
                  ),
                  Text(
                    '•• ${account.number}',
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                  if (share != null && share.accountId == account.id)
                    Text(
                      sharedCardText(
                        AppLocalizations.of(context),
                        otherPersonName(AppLocalizations.of(context), account),
                        share,
                      ),
                      style: TextStyle(fontSize: 11, color: p.textMuted),
                    ),
                ],
              ),
            ),
            Text(
              balance?.format(locale) ?? '',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            if (editable)
              Tooltip(
                message: AppLocalizations.of(context).editAccountTooltip,
                child: Semantics(
                  button: true,
                  label: AppLocalizations.of(context).editAccountTooltip,
                  child: GestureDetector(
                    key: Key('account.edit.${account.id}'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => showAccountSheet(
                      context,
                      account: account,
                      balance: balance,
                      onShare: onShare,
                    ),
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(Icons.edit_rounded, size: 18, color: p.ink),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The "Épargne" or "Joint" pill on an account card.
class _KindBadge extends StatelessWidget {
  const _KindBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: p.ink,
        ),
      ),
    );
  }
}

class _AddAccountButton extends StatelessWidget {
  const _AddAccountButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: CustomPaint(
        painter: DashedBorderPainter(color: p.textSecondary, radius: 22),
        child: Container(
          height: 56,
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 18, color: p.ink),
              const SizedBox(width: 6),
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
