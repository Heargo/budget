import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/accounts.dart';
import '../../../application/categories.dart';
import '../../../application/entry.dart';
import '../../../application/month_spent.dart';
import '../../../domain/budget/budget_allocation.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/field_decoration.dart';

/// Step of the account budget buttons, in cents.
const _accountStep = 5000;

/// Step of the category budget buttons, in cents.
const _categoryStep = 1000;

/// Account budgets against category budgets: how the month is split.
class BudgetScreen extends ConsumerWidget {
  const BudgetScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final spent = ref.watch(monthSpentProvider);
    final allocation = budgetAllocation(accounts, categories);
    final expenses =
        [
          for (final c in categories)
            if (c.type == CategoryType.expense && !c.archived) c,
        ]..sort(
          (a, b) =>
              (b.monthlyBudget?.cents ?? 0) - (a.monthlyBudget?.cents ?? 0),
        );
    String money(Money m) => m.format(locale, dropZeroCents: true);

    final over = allocation.state == AllocationState.over;
    final status = switch (allocation.state) {
      AllocationState.unallocated => l10n.budgetUnallocated(
        money(allocation.gap),
      ),
      AllocationState.balanced => l10n.budgetBalanced,
      AllocationState.over => l10n.budgetOver(money(allocation.gap)),
    };
    final rest = over
        ? l10n.budgetBeyondLine(money(allocation.gap))
        : l10n.budgetRestLine(money(allocation.gap));
    final ratio = allocation.accountsTotal.cents == 0
        ? 1.0
        : (allocation.categoriesTotal.cents / allocation.accountsTotal.cents)
              .clamp(0.0, 1.0);
    final categoriesTotal = money(allocation.categoriesTotal);

    Future<void> setAccount(Account a, int cents) => setAccountMonthlyBudget(
      ref.read(useCaseRefProvider),
      a.id,
      cents <= 0 ? null : Money(cents),
    );
    Future<void> setCategory(Category c, int cents) => setCategoryMonthlyBudget(
      ref.read(useCaseRefProvider),
      c.id,
      cents <= 0 ? null : Money(cents),
    );

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                key: const Key('budget.back'),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.of(context).maybePop(),
                constraints: const BoxConstraints.tightFor(
                  width: 44,
                  height: 44,
                ),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: p.card,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  minimumSize: const Size(44, 44),
                  maximumSize: const Size(44, 44),
                ),
                icon: Icon(Icons.chevron_left_rounded, color: p.ink),
              ),
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 200),
                child: Text(
                  l10n.budgetTitle,
                  style: TextStyle(
                    fontSize: 31,
                    height: 1.12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.6,
                    color: p.ink,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                key: const Key('budget.summary'),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 20,
                ),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.budgetAccountsTotalLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                money(allocation.accountsTotal),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -0.8,
                                  color: p.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          key: const Key('budget.status'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: over ? p.danger : p.a2,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: over ? Colors.white : p.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 12,
                        color: over ? p.danger : p.a2,
                        backgroundColor: p.line,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.budgetCategoriesLine(categoriesTotal),
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                        Text(
                          rest,
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _Title(l10n.budgetAccountsSection),
              _WhiteCard(
                key: const Key('budget.accounts'),
                children: [
                  for (final a in accounts)
                    _BudgetRow(
                      rowKey: Key('budget.account.${a.id}'),
                      keyPrefix: 'budget.account.${a.id}',
                      icon: Icons.account_balance_rounded,
                      iconSize: 38,
                      color: p.resolve(a.colorRef),
                      name: a.name,
                      nameWeight: FontWeight.w600,
                      sub: (a.monthlyBudget?.cents ?? 0) > 0
                          ? l10n.budgetSpentThisMonth(
                              Money(spent.byAccount[a.id] ?? 0)
                                  .formatRounded(locale),
                            )
                          : l10n.budgetNoBudget,
                      subSize: 11,
                      budget: a.monthlyBudget,
                      step: _accountStep,
                      amountWidth: 64,
                      onChange: (cents) => setAccount(a, cents),
                      onTap: () => _editBudget(
                        context,
                        ref,
                        title: a.name,
                        current: a.monthlyBudget,
                        save: (m) => setAccountMonthlyBudget(
                          ref.read(useCaseRefProvider),
                          a.id,
                          m,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(child: _Title(l10n.budgetCategoriesSection)),
                  Text(
                    categoriesTotal,
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ],
              ),
              _WhiteCard(
                children: [
                  for (final c in expenses)
                    _categoryRow(
                      context,
                      ref,
                      c,
                      spent: spent.byCategory[c.id] ?? 0,
                      total: allocation.categoriesTotal.cents,
                      money: money,
                      setCategory: setCategory,
                    ),
                ],
              ),
              if (allocation.withoutBudget.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.budgetWithoutBudget(allocation.withoutBudget.length),
                  key: const Key('budget.withoutBudget'),
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
              ],
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  l10n.budgetNote,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.45,
                    color: p.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryRow(
    BuildContext context,
    WidgetRef ref,
    Category c, {
    required int spent,
    required int total,
    required String Function(Money) money,
    required Future<void> Function(Category, int) setCategory,
  }) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final budget = c.monthlyBudget?.cents ?? 0;
    final sub = budget > 0
        ? l10n.budgetShareSpent(
            total == 0 ? 0 : (budget * 100 / total).round(),
            Money(spent).formatRounded(locale),
          )
        : spent > 0
        ? l10n.budgetNoBudgetSpent(Money(spent).formatRounded(locale))
        : l10n.budgetNoBudget;
    final key = 'budget.category.${c.id}';
    return _BudgetRow(
      rowKey: Key(key),
      keyPrefix: key,
      icon: categoryIcon(c.iconId),
      iconSize: 34,
      color: p.resolve(c.colorRef),
      name: c.name,
      nameWeight: FontWeight.w500,
      sub: sub,
      subSize: 10,
      budget: c.monthlyBudget,
      step: _categoryStep,
      amountWidth: 56,
      overspent: budget > 0 && spent > budget,
      gauge: budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0,
      onChange: (cents) => setCategory(c, cents),
      onTap: () => _editBudget(
        context,
        ref,
        title: c.name,
        current: c.monthlyBudget,
        save: (m) =>
            setCategoryMonthlyBudget(ref.read(useCaseRefProvider), c.id, m),
      ),
    );
  }
}

Future<void> _editBudget(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required Money? current,
  required Future<void> Function(Money?) save,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _BudgetSheet(title: title, current: current, save: save),
);

class _BudgetSheet extends StatefulWidget {
  const _BudgetSheet({
    required this.title,
    required this.current,
    required this.save,
  });

  final String title;
  final Money? current;
  final Future<void> Function(Money?) save;

  @override
  State<_BudgetSheet> createState() => _BudgetSheetState();
}

class _BudgetSheetState extends State<_BudgetSheet> {
  late final _controller = TextEditingController(
    text: widget.current == null ? '' : formatEuroInput(widget.current!.cents),
  );
  bool _invalid = false;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    final text = _controller.text.trim();
    final cents = parseBudgetCents(text);
    if (text.isNotEmpty && cents == null) {
      setState(() => _invalid = true);
      return;
    }
    _saving = true;
    final navigator = Navigator.of(context);
    try {
      await widget.save(cents == null ? null : Money(cents));
      navigator.pop();
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return BottomSheetScaffold(
      title: widget.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            decoration: fieldDecoration(p, l10n.monthlyBudgetLabel).copyWith(
              suffixText: l10n.perMonthSuffix,
              errorText: _invalid ? l10n.invalidAmount : null,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _submit,
              child: Text(
                l10n.saveButton,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: context.palette.ink,
      ),
    ),
  );
}

/// One white card holding rows separated by a hairline.
class _WhiteCard extends StatelessWidget {
  const _WhiteCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++)
            DecoratedBox(
              decoration: BoxDecoration(
                border: i == children.length - 1
                    ? null
                    : Border(bottom: BorderSide(color: p.line)),
              ),
              child: SizedBox(width: double.infinity, child: children[i]),
            ),
        ],
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.rowKey,
    required this.keyPrefix,
    required this.icon,
    required this.iconSize,
    required this.color,
    required this.name,
    required this.nameWeight,
    required this.sub,
    required this.subSize,
    required this.budget,
    required this.step,
    required this.amountWidth,
    required this.onChange,
    required this.onTap,
    this.gauge,
    this.overspent = false,
  });

  final Key rowKey;
  final String keyPrefix;
  final IconData icon;
  final double iconSize;
  final Color color;
  final String name;
  final FontWeight nameWeight;
  final String sub;
  final double subSize;
  final Money? budget;

  /// Step of the - and + buttons, in cents.
  final int step;
  final double amountWidth;
  final void Function(int cents) onChange;
  final VoidCallback onTap;

  /// Spent over budget (0 to 1) of the thin gauge under the row; none if null.
  final double? gauge;
  final bool overspent;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final cents = budget?.cents ?? 0;
    final stepText = Money(step).format(locale, dropZeroCents: true);
    return InkWell(
      key: rowKey,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: iconSize,
                  height: iconSize,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 17, color: p.ink),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: nameWeight,
                          color: p.ink,
                        ),
                      ),
                      Text(
                        sub,
                        style: TextStyle(
                          fontSize: subSize,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                _StepButton(
                  key: Key('$keyPrefix.dec'),
                  label: '−',
                  tooltip: l10n.budgetDecTooltip(stepText),
                  onPressed: () => onChange((cents - step).clamp(0, cents)),
                ),
                InkWell(
                  onTap: onTap,
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: amountWidth,
                      minHeight: 36,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      cents > 0
                          ? Money(cents).format(locale, dropZeroCents: true)
                          : '–',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: overspent ? p.danger : p.ink,
                      ),
                    ),
                  ),
                ),
                _StepButton(
                  key: Key('$keyPrefix.inc'),
                  label: '+',
                  tooltip: l10n.budgetIncTooltip(stepText),
                  onPressed: () => onChange(cents + step),
                ),
              ],
            ),
            if (gauge != null) ...[
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.only(left: 44),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    key: Key('$keyPrefix.gauge'),
                    value: gauge,
                    minHeight: 4,
                    color: overspent ? p.danger : p.ink,
                    backgroundColor: p.line,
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

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.bg,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(
              child: Text(label, style: TextStyle(fontSize: 16, color: p.ink)),
            ),
          ),
        ),
      ),
    );
  }
}
