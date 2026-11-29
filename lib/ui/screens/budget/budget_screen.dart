import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/accounts.dart';
import '../../../application/categories.dart';
import '../../../application/entry.dart';
import '../../../domain/budget/budget_allocation.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/field_decoration.dart';
import '../../widgets/icon_circle.dart';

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
    final allocation = budgetAllocation(accounts, categories);
    final expenses = categories
        .where((c) => c.type == CategoryType.expense && !c.archived)
        .toList();
    String money(Money m) => m.format(locale, dropZeroCents: true);

    final status = switch (allocation.state) {
      AllocationState.unallocated => l10n.budgetUnallocated(
        money(allocation.gap),
      ),
      AllocationState.balanced => l10n.budgetBalanced,
      AllocationState.over => l10n.budgetOver(money(allocation.gap)),
    };
    final statusColor = switch (allocation.state) {
      AllocationState.unallocated => p.a3,
      AllocationState.balanced => p.a2,
      AllocationState.over => p.negative,
    };
    final ratio = allocation.accountsTotal.cents == 0
        ? (allocation.categoriesTotal.cents > 0 ? 1.0 : 0.0)
        : (allocation.categoriesTotal.cents / allocation.accountsTotal.cents)
              .clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    key: const Key('budget.back'),
                    tooltip: MaterialLocalizations.of(context)
                        .backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    l10n.budgetTitle,
                    style: TextStyle(
                      fontSize: 31,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                key: const Key('budget.summary'),
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: p.ink),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _TotalRow(
                        label: l10n.budgetAccountsTotalLabel,
                        value: money(allocation.accountsTotal),
                      ),
                      const SizedBox(height: 8),
                      _TotalRow(
                        label: l10n.budgetCategoriesTotalLabel,
                        value: money(allocation.categoriesTotal),
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 8,
                          color: statusColor,
                          backgroundColor: p.line,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        key: const Key('budget.status'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status,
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
              ),
              const SizedBox(height: 22),
              _Title(l10n.budgetAccountsSection),
              for (final a in accounts)
                _BudgetRow(
                  rowKey: Key('budget.account.${a.id}'),
                  icon: Icons.account_balance_wallet_rounded,
                  color: p.resolve(a.colorRef),
                  name: a.name,
                  budget: a.monthlyBudget,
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
              const SizedBox(height: 22),
              _Title(l10n.budgetCategoriesSection),
              for (final c in expenses)
                _BudgetRow(
                  rowKey: Key('budget.category.${c.id}'),
                  icon: categoryIcon(c.iconId),
                  color: p.resolve(c.colorRef),
                  name: c.name,
                  budget: c.monthlyBudget,
                  onTap: () => _editBudget(
                    context,
                    ref,
                    title: c.name,
                    current: c.monthlyBudget,
                    save: (m) => setCategoryMonthlyBudget(
                      ref.read(useCaseRefProvider),
                      c.id,
                      m,
                    ),
                  ),
                ),
              if (allocation.withoutBudget.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  l10n.budgetWithoutBudget(allocation.withoutBudget.length),
                  key: const Key('budget.withoutBudget'),
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
              ],
            ],
          ),
        ),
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

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(fontSize: 13, color: context.palette.textSecondary),
        ),
      ),
      Text(
        value,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
    ],
  );
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: context.palette.ink,
      ),
    ),
  );
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.rowKey,
    required this.icon,
    required this.color,
    required this.name,
    required this.budget,
    required this.onTap,
  });

  final Key rowKey;
  final IconData icon;
  final Color color;
  final String name;
  final Money? budget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          key: rowKey,
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  IconCircle(icon: icon, color: color),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      name,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                  ),
                  Text(
                    budget?.format(locale, dropZeroCents: true) ??
                        l10n.statsNoBudget,
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
