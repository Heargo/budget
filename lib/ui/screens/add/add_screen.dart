import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/entry.dart';
import '../../../application/providers.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../domain/recurrence/recurrence.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/category_icons.dart';
import 'account_sheet.dart';
import 'amount_input_logic.dart';
import 'new_category_sheet.dart';
import 'repeat_sheet.dart';
import 'repeat_summary_logic.dart';

enum _EntryType { expense, income, transfer }

/// "Nouvelle opération": expense, income or transfer entry.
class AddScreen extends ConsumerStatefulWidget {
  const AddScreen({
    super.key,
    this.startAsTransfer = false,
    this.startRepeating = false,
    this.accountId,
  });

  /// Opens with Répétition set to "Chaque mois" (adding a scheduled payment).
  final bool startRepeating;

  /// Preselected account.
  final String? accountId;

  /// Opens in transfer mode (Depuis / Vers).
  final bool startAsTransfer;

  @override
  ConsumerState<AddScreen> createState() => _AddScreenState();
}

class _AddScreenState extends ConsumerState<AddScreen> {
  late _EntryType _type = widget.startAsTransfer
      ? _EntryType.transfer
      : _EntryType.expense;
  String _amount = '';
  String? _categoryId;
  late String? _accountId = widget.accountId;
  String? _toAccountId;
  late Recurrence? _repeat = widget.startRepeating
      ? RecurrencePreset.monthly.toRecurrence(start: _today)
      : null;

  CategoryType get _categoryType =>
      _type == _EntryType.income ? CategoryType.income : CategoryType.expense;

  List<Category> _categories() =>
      (ref.watch(categoriesProvider).value ?? const <Category>[])
          .where((c) => c.type == _categoryType && !c.archived)
          .toList();

  Account? _pick(List<Account> accounts, String? id, {String? excluding}) {
    final candidates = accounts.where((a) => a.id != excluding).toList();
    for (final a in candidates) {
      if (a.id == id) return a;
    }
    return candidates.isEmpty ? null : candidates.first;
  }

  Future<void> _chooseAccount({
    required List<Account> accounts,
    required String? selectedId,
    required ValueChanged<String> onChosen,
  }) async {
    final id = await showAccountSheet(
      context,
      accounts: accounts,
      selectedId: selectedId,
    );
    if (id != null) onChosen(id);
  }

  DateTime get _today {
    final now = ref.read(clockProvider).now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> _chooseRepeat() async {
    final today = _today;
    final chosen = await showRepeatSheet(
      context,
      today: today,
      initial: _repeat ?? RecurrencePreset.once.toRecurrence(start: today),
    );
    if (chosen != null && mounted) setState(() => _repeat = chosen);
  }

  Future<void> _newCategory() async {
    final created = await showNewCategorySheet(
      context,
      initialType: _categoryType,
    );
    if (created == null || !mounted) return;
    setState(() {
      _type = created.type == CategoryType.income
          ? _EntryType.income
          : _EntryType.expense;
      _categoryId = created.id;
    });
  }

  Future<void> _save({
    required Account? account,
    required Account? toAccount,
    required String? categoryId,
    required String? categoryName,
  }) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final cents = amountToCents(_amount);
    if (cents == null || cents <= 0) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.amountRequired)));
      return;
    }
    if (account == null) return;
    final repository = ref.read(transactionRepositoryProvider);
    final clock = ref.read(clockProvider);
    final repeat = _repeat;
    final scheduled = ref.read(scheduledPaymentRepositoryProvider);
    if (_type == _EntryType.transfer) {
      if (toAccount == null) return;
      await addTransfer(
        repository: repository,
        clock: clock,
        fromAccountId: account.id,
        toAccountId: toAccount.id,
        amount: Money(cents),
        label: l10n.transferLabel,
      );
    } else {
      await addTransaction(
        repository: repository,
        clock: clock,
        accountId: account.id,
        amount: Money(_type == _EntryType.expense ? -cents : cents),
        label: categoryName ?? l10n.segmentExpense,
        categoryId: categoryId,
      );
    }
    if (repeat != null) {
      final isTransfer = _type == _EntryType.transfer;
      await scheduleRepeat(
        repository: scheduled,
        recurrence: repeat,
        accountId: account.id,
        toAccountId: isTransfer ? toAccount?.id : null,
        amount: Money(_type == _EntryType.income ? cents : -cents),
        label: isTransfer
            ? l10n.transferLabel
            : categoryName ?? l10n.segmentExpense,
        categoryId: isTransfer ? null : categoryId,
      );
    }
    messenger.showSnackBar(SnackBar(content: Text(l10n.transactionSaved)));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories = _categories();
    final category = categories.isEmpty
        ? null
        : categories.firstWhere(
            (c) => c.id == _categoryId,
            orElse: () => categories.first,
          );
    final account = _pick(accounts, _accountId);
    final toAccount = _pick(accounts, _toAccountId, excluding: account?.id);

    final top = _TopContent(
      type: _type,
      amount: _amount,
      categories: categories,
      selectedCategory: category,
      account: account,
      toAccount: toAccount,
      repeat: _repeat,
      today: _today,
      onRepeat: _chooseRepeat,
      onType: (t) => setState(() => _type = t),
      onCategory: (c) => setState(() => _categoryId = c.id),
      onNewCategory: _newCategory,
      onAccount: () => _chooseAccount(
        accounts: accounts,
        selectedId: account?.id,
        onChosen: (id) => setState(() => _accountId = id),
      ),
      onToAccount: () => _chooseAccount(
        accounts: accounts.where((a) => a.id != account?.id).toList(),
        selectedId: toAccount?.id,
        onChosen: (id) => setState(() => _toAccountId = id),
      ),
    );
    final bottom = _Bottom(
      onKey: (k) => setState(() => _amount = applyKey(_amount, k)),
      onSave: () => _save(
        account: account,
        toAccount: toAccount,
        categoryId: category?.id,
        categoryName: category?.name,
      ),
    );

    return Scaffold(
      backgroundColor: p.card,
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              title: l10n.newTransactionTitle,
              closeTooltip: l10n.closeTooltip,
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Wide windows (desktop, tablet): keypad beside the form.
                  if (constraints.maxWidth >= 640) {
                    return Row(
                      children: [
                        Expanded(child: SingleChildScrollView(child: top)),
                        SizedBox(width: 340, child: bottom),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(child: SingleChildScrollView(child: top)),
                      bottom,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.closeTooltip});

  final String title;
  final String closeTooltip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          Tooltip(
            message: closeTooltip,
            child: Semantics(
              button: true,
              label: closeTooltip,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.bg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.close_rounded, color: p.ink, size: 22),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _TopContent extends StatelessWidget {
  const _TopContent({
    required this.type,
    required this.amount,
    required this.categories,
    required this.selectedCategory,
    required this.account,
    required this.toAccount,
    required this.repeat,
    required this.today,
    required this.onRepeat,
    required this.onType,
    required this.onCategory,
    required this.onNewCategory,
    required this.onAccount,
    required this.onToAccount,
  });

  final _EntryType type;
  final String amount;
  final List<Category> categories;
  final Category? selectedCategory;
  final Account? account;
  final Account? toAccount;
  final Recurrence? repeat;
  final DateTime today;
  final VoidCallback onRepeat;
  final ValueChanged<_EntryType> onType;
  final ValueChanged<Category> onCategory;
  final VoidCallback onNewCategory;
  final VoidCallback onAccount;
  final VoidCallback onToAccount;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final repeating = repeat != null && repeat!.occurrence(1) != null;
    final sign = switch (type) {
      _EntryType.expense => '−',
      _EntryType.income => '+',
      _EntryType.transfer => '',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Segment(
            labels: [
              l10n.segmentExpense,
              l10n.segmentIncome,
              l10n.segmentTransfer,
            ],
            selected: type.index,
            onSelect: (i) => onType(_EntryType.values[i]),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              '$sign${amount.isEmpty ? '0' : amount} €',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ),
          Center(
            child: Text(
              l10n.todayHint,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
          ),
          const SizedBox(height: 12),
          if (type != _EntryType.transfer) ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    type == _EntryType.income
                        ? l10n.categoryOfIncome
                        : l10n.categoryOfExpense,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: p.ink,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onNewCategory,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      l10n.newCategoryButton,
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _CategoryGrid(
              categories: categories,
              selected: selectedCategory,
              onSelect: onCategory,
            ),
            const SizedBox(height: 12),
          ],
          _OptionsBlock(
            children: [
              if (type == _EntryType.transfer) ...[
                _AccountRow(
                  label: l10n.optionFrom,
                  account: account,
                  onTap: onAccount,
                ),
                _AccountRow(
                  label: l10n.optionTo,
                  account: toAccount,
                  onTap: onToAccount,
                ),
              ] else
                _AccountRow(
                  label: l10n.optionAccount,
                  account: account,
                  onTap: onAccount,
                ),
              _OptionRow(
                leading: Icon(Icons.repeat_rounded, color: p.ink, size: 16),
                leadingColor: repeating ? p.a2 : p.card,
                label: l10n.optionRepeat,
                value: repeat == null
                    ? l10n.repeatOnce
                    : repeatSummary(
                        repeat!,
                        today: today,
                        l10n: l10n,
                        locale: Localizations.localeOf(context).languageCode,
                      ),
                onTap: onRepeat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.labels,
    required this.selected,
    required this.onSelect,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: 44,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelect(i),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? p.ink : null,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: i == selected ? p.card : p.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.categories,
    required this.selected,
    required this.onSelect,
  });

  static const _tile = 58.0;

  final List<Category> categories;
  final Category? selected;
  final ValueChanged<Category> onSelect;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // 4 columns fill the width; more categories scroll horizontally.
        final gap = ((constraints.maxWidth - 4 * _tile) / 3).clamp(
          8.0,
          double.infinity,
        );
        return SizedBox(
          height: 2 * _tile + 8,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            itemCount: categories.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: _tile,
              mainAxisSpacing: gap,
              crossAxisSpacing: 8,
            ),
            itemBuilder: (context, i) => _CategoryTile(
              category: categories[i],
              selected: categories[i].id == selected?.id,
              onTap: () => onSelect(categories[i]),
            ),
          ),
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? p.ink : Colors.transparent,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: selected ? p.ink : p.resolve(category.colorRef),
                shape: BoxShape.circle,
              ),
              child: Icon(
                categoryIcon(category.iconId),
                size: 14,
                color: selected ? p.card : p.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10, color: p.ink),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionsBlock extends StatelessWidget {
  const _OptionsBlock({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(children: children),
    );
  }
}

class _AccountRow extends ConsumerWidget {
  const _AccountRow({
    required this.label,
    required this.account,
    required this.onTap,
  });

  final String label;
  final Account? account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final a = account;
    final balance = a == null
        ? null
        : ref.watch(accountBalanceProvider(a.id)).value;
    return _OptionRow(
      leading: const SizedBox.shrink(),
      leadingColor: a == null ? p.card : p.resolve(a.colorRef),
      label: label,
      value: a?.name ?? '',
      trailingText: balance?.format(locale),
      onTap: onTap,
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({
    required this.leading,
    required this.leadingColor,
    required this.label,
    required this.value,
    this.trailingText,
    this.onTap,
  });

  final Widget leading;
  final Color leadingColor;
  final String label;
  final String value;
  final String? trailingText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: leadingColor,
                shape: BoxShape.circle,
              ),
              child: leading,
            ),
            const SizedBox(width: 12),
            Text(label, style: TextStyle(fontSize: 13, color: p.textSecondary)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(
                trailingText!,
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
            ],
            Icon(Icons.chevron_right_rounded, color: p.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom({required this.onKey, required this.onSave});

  final ValueChanged<AmountKey> onKey;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    Widget key(Widget child, AmountKey k, {String? label}) => Expanded(
      child: Center(
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onKey(k),
            child: Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: p.bg, shape: BoxShape.circle),
              child: child,
            ),
          ),
        ),
      ),
    );
    Widget digit(int n) => key(
      Text(
        '$n',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: p.ink,
        ),
      ),
      AmountKey.digit(n),
    );
    Widget row(List<Widget> keys) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(children: keys),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row([digit(1), digit(2), digit(3)]),
          row([digit(4), digit(5), digit(6)]),
          row([digit(7), digit(8), digit(9)]),
          row([
            key(
              Text(
                ',',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
              AmountKey.comma,
            ),
            digit(0),
            key(
              Icon(Icons.backspace_outlined, color: p.ink, size: 20),
              AmountKey.delete,
              label: l10n.deleteKeyTooltip,
            ),
          ]),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              key: const Key('add.save'),
              onPressed: onSave,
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
