import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/auto_backup.dart';
import '../../../application/bank_access.dart';
import '../../../application/bank_connection.dart';
import '../../../application/categories.dart';
import '../../../application/default_account.dart';
import '../../../application/entry.dart';
import '../../../application/palette.dart';
import '../../../application/providers.dart';
import '../../../application/settings.dart';
import '../../../domain/budget/budget_allocation.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../domain/settings_repository.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/account_picker_sheet.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/icon_circle.dart';
import '../../widgets/new_category_sheet.dart';
import '../../widgets/reorder_rows.dart';
import '../../widgets/segmented_toggle.dart';
import 'add_bank_screen.dart';
import 'auto_backup_sheet.dart';
import 'auto_backup_text.dart';
import 'bank_access_sheet.dart';
import 'bank_help_screen.dart';
import 'export_backup_sheet.dart';
import 'import_spreadsheet_sheet.dart';
import 'log_screen.dart';
import 'restore_backup_sheet.dart';

String _paletteName(AppLocalizations l10n, PaletteId id) => switch (id) {
  PaletteId.pastel => l10n.settingsPaletteName_pastel,
  PaletteId.ocean => l10n.settingsPaletteName_ocean,
  PaletteId.sunset => l10n.settingsPaletteName_sunset,
  PaletteId.sage => l10n.settingsPaletteName_sage,
};

/// Settings: palette, categories, sync switches and bank access.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.onOpenBudget});

  /// Opens the budget allocation screen (navigation is the shell's job).
  final VoidCallback? onOpenBudget;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final current = ref.watch(paletteProvider).value ?? PaletteId.pastel;
    final active = categories.where((c) => !c.archived);
    final expenses = active.where((c) => c.type == CategoryType.expense);
    final incomes = active.where((c) => c.type == CategoryType.income);

    return Scaffold(
      backgroundColor: p.bg,
      body: ColoredBox(
        key: const Key('app.background'),
        color: p.bg,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide = constraints.maxWidth >= 600;
                final palette = <Widget>[
                  _Title(l10n.settingsPaletteTitle),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.2,
                    children: [
                      for (final id in PaletteId.values)
                        _PaletteChoice(
                          id: id,
                          label: _paletteName(l10n, id),
                          selected: id == current,
                          onTap: () =>
                              ref.read(paletteProvider.notifier).select(id),
                        ),
                    ],
                  ),
                ];
                final accountsSection = <Widget>[
                  _Title(l10n.settingsAccountsTitle),
                  const _DefaultAccountRow(),
                  const SizedBox(height: 12),
                  const _HomeFilterRow(),
                  if (onOpenBudget != null) ...[
                    const SizedBox(height: 12),
                    _BudgetRow(onTap: onOpenBudget!),
                  ],
                ];
                final categoriesSection = <Widget>[
                  _Title(l10n.settingsCategoriesTitle),
                  _Card(
                    child: Column(
                      children: [
                        _CategoryGroup(
                          label: l10n.settingsExpensesGroup(expenses.length),
                          categories: expenses.toList(),
                          addKey: const Key('settings.addCategory.expense'),
                          type: CategoryType.expense,
                        ),
                        const SizedBox(height: 16),
                        _CategoryGroup(
                          label: l10n.settingsIncomeGroup(incomes.length),
                          categories: incomes.toList(),
                          addKey: const Key('settings.addCategory.income'),
                          type: CategoryType.income,
                        ),
                      ],
                    ),
                  ),
                ];
                final sync = <Widget>[
                  _Title(l10n.settingsSyncTitle),
                  _Card(
                    child: Column(
                      children: [
                        _SwitchRow(
                          switchKey: const Key('settings.syncOnLaunch'),
                          label: l10n.settingsSyncOnLaunch,
                          provider: syncOnLaunchProvider,
                        ),
                        _SwitchRow(
                          switchKey: const Key('settings.biometricLock'),
                          label: l10n.settingsBiometricLock,
                          provider: biometricLockProvider,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  const _BankAccessCard(),
                ];
                final data = <Widget>[
                  _Title(l10n.settingsDataTitle),
                  _Card(
                    child: Column(
                      children: [
                        const _AutoBackupRow(),
                        _ActionRow(
                          rowKey: const Key('settings.data.export'),
                          icon: Icons.upload_file_rounded,
                          label: l10n.settingsExportBackup,
                          onTap: () => showExportBackupSheet(context),
                        ),
                        _ActionRow(
                          rowKey: const Key('settings.data.restore'),
                          icon: Icons.settings_backup_restore_rounded,
                          label: l10n.settingsRestoreBackup,
                          onTap: () => showRestoreBackupSheet(context),
                        ),
                        _ActionRow(
                          rowKey: const Key('settings.data.import'),
                          icon: Icons.table_chart_rounded,
                          label: l10n.settingsImportSpreadsheet,
                          onTap: () => showImportSpreadsheetSheet(context),
                        ),
                        _ActionRow(
                          rowKey: const Key('settings.log'),
                          icon: Icons.receipt_long_rounded,
                          label: l10n.settingsLog,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const LogScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          key: const Key('settings.back'),
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: Icon(Icons.arrow_back_rounded, color: p.ink),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          l10n.settingsTitle,
                          style: TextStyle(
                            fontSize: 31,
                            fontWeight: FontWeight.w700,
                            color: p.ink,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ...categoriesSection,
                                const SizedBox(height: 22),
                                ...accountsSection,
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ...palette,
                                const SizedBox(height: 22),
                                ...sync,
                                const SizedBox(height: 22),
                                ...data,
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      ...palette,
                      const SizedBox(height: 22),
                      ...accountsSection,
                      const SizedBox(height: 22),
                      ...categoriesSection,
                      const SizedBox(height: 22),
                      ...sync,
                      const SizedBox(height: 22),
                      ...data,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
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

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: context.palette.card,
      borderRadius: BorderRadius.circular(24),
    ),
    child: child,
  );
}

class _PaletteChoice extends StatelessWidget {
  const _PaletteChoice({
    required this.id,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final PaletteId id;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final colors = Palettes.of(id);
    Widget dot(Color c, {bool last = false}) => Padding(
      padding: EdgeInsets.only(right: last ? 0 : 4),
      child: DecoratedBox(
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
        child: const SizedBox(width: 24, height: 24),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        key: Key('settings.palette.${id.name}'),
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? p.ink : p.card, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    dot(colors.a1),
                    dot(colors.a2),
                    dot(colors.a3),
                    dot(colors.accent, last: true),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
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

/// A 32 dp pill: [fill] background, optional [outline] contour.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.pillKey,
    required this.label,
    required this.onTap,
    this.fill,
    this.outline,
  });

  final Key pillKey;
  final String label;
  final VoidCallback onTap;
  final Color? fill;
  final Color? outline;

  @override
  Widget build(BuildContext context) => SizedBox(
    key: pillKey,
    height: 32,
    child: Material(
      color: fill ?? Colors.transparent,
      shape: StadiumBorder(
        side: outline == null ? BorderSide.none : BorderSide(color: outline!),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.palette.ink,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final c = category;
    return Tooltip(
      message: c.name,
      child: SizedBox(
        key: Key('settings.category.${c.id}'),
        height: 32,
        child: Material(
          color: p.resolve(c.colorRef),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => showNewCategorySheet(context, category: c),
            child: Padding(
              padding: const EdgeInsets.only(left: 4, right: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.card,
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox(
                      width: 24,
                      height: 24,
                      child: Icon(
                        categoryIcon(c.iconId),
                        size: 14,
                        color: p.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    c.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: p.ink,
                    ),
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

/// "Budget mensuel": total of the account budgets and what is unallocated.
class _BudgetRow extends ConsumerWidget {
  const _BudgetRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final allocation = budgetAllocation(accounts, categories);
    String money(Money m) => m.format(locale, dropZeroCents: true);
    final status = switch (allocation.state) {
      AllocationState.unallocated => l10n.budgetUnallocated(
        money(allocation.gap),
      ),
      AllocationState.balanced => l10n.budgetBalanced,
      AllocationState.over => l10n.budgetOver(money(allocation.gap)),
    };
    return _Card(
      child: InkWell(
        key: const Key('settings.budget'),
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              IconCircle(icon: Icons.pie_chart_rounded, color: p.a2),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsBudget,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: p.ink,
                      ),
                    ),
                    Text(
                      l10n.settingsBudgetSummary(
                        money(allocation.accountsTotal),
                        status,
                      ),
                      style: TextStyle(fontSize: 11, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryGroup extends ConsumerStatefulWidget {
  const _CategoryGroup({
    required this.label,
    required this.categories,
    required this.addKey,
    required this.type,
  });

  final String label;
  final List<Category> categories;
  final Key addKey;
  final CategoryType type;

  @override
  ConsumerState<_CategoryGroup> createState() => _CategoryGroupState();
}

class _CategoryGroupState extends ConsumerState<_CategoryGroup> {
  /// The order being edited; null outside the reorder mode.
  List<Category>? _draft;

  Future<void> _toggleReorder() async {
    final draft = _draft;
    if (draft == null) {
      setState(() => _draft = widget.categories);
      return;
    }
    await reorderCategories(ref.read(useCaseRefProvider), [
      for (final c in draft) c.id,
    ]);
    if (mounted) setState(() => _draft = null);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final addKey = widget.addKey;
    final type = widget.type;
    final draft = _draft;
    final categories = widget.categories;
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Pill(
                  pillKey: Key('settings.reorder.${type.name}'),
                  label: draft == null ? l10n.reorderButton : l10n.reorderDone,
                  outline: p.outline,
                  onTap: _toggleReorder,
                ),
                if (draft == null) ...[
                  const SizedBox(width: 6),
                  _Pill(
                    pillKey: addKey,
                    label: l10n.settingsAddCategory,
                    fill: p.soft,
                    onTap: () =>
                        showNewCategorySheet(context, initialType: type),
                  ),
                ],
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (draft != null)
          ReorderRows<Category>(
            items: draft,
            idOf: (c) => c.id,
            rowBuilder: (context, c) => Row(
              children: [
                IconCircle(
                  icon: categoryIcon(c.iconId),
                  color: p.resolve(c.colorRef),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    c.name,
                    style: TextStyle(fontSize: 14, color: p.ink),
                  ),
                ),
              ],
            ),
            onReorder: (next) => setState(() => _draft = next),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final c in categories) _CategoryChip(category: c)],
          ),
      ],
    );
  }
}

class _SwitchRow extends ConsumerWidget {
  const _SwitchRow({
    required this.switchKey,
    required this.label,
    required this.provider,
  });

  final Key switchKey;
  final String label;
  final AsyncNotifierProvider<BoolSettingNotifier, bool> provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final value = ref.watch(provider).value ?? false;
    return Row(
      children: [
        Expanded(
          child: Text(label, style: TextStyle(fontSize: 15, color: p.ink)),
        ),
        Switch(
          key: switchKey,
          value: value,
          onChanged: (v) => ref.read(provider.notifier).set(v),
        ),
      ],
    );
  }
}

/// A tappable row of the Données section; no [onTap] means not available yet.
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.rowKey,
    required this.icon,
    required this.label,
    this.onTap,
  });

  final Key rowKey;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      key: rowKey,
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            IconCircle(icon: icon, color: p.a2),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  color: onTap == null ? p.textSecondary : p.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Sauvegarde automatique": the state in the subtitle, opens its sheet.
class _AutoBackupRow extends ConsumerWidget {
  const _AutoBackupRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final settings =
        ref.watch(autoBackupSettingsProvider).value ??
        const AutoBackupSettings();
    final subtitle = autoBackupSubtitle(
      l10n,
      settings,
      ref.read(clockProvider).now(),
      Localizations.localeOf(context).languageCode,
    );
    // Three failures in a row: the row turns into an alert.
    final alert = settings.consecutiveFailures >= 3;
    return InkWell(
      key: const Key('settings.autoBackup'),
      onTap: () => showAutoBackupSheet(context),
      borderRadius: BorderRadius.circular(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            IconCircle(
              icon: alert ? Icons.warning_amber_rounded : Icons.backup_rounded,
              color: alert ? p.danger : p.a2,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.settingsAutoBackup,
                    style: TextStyle(fontSize: 15, color: p.ink),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: alert ? p.danger : p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The default account: opens the account sheet to change it.
class _DefaultAccountRow extends ConsumerWidget {
  const _DefaultAccountRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final id = ref.watch(defaultAccountIdProvider);
    final name = accounts.where((a) => a.id == id).firstOrNull?.name ?? '';
    return _Card(
      child: InkWell(
        key: const Key('settings.defaultAccount'),
        borderRadius: BorderRadius.circular(16),
        onTap: accounts.isEmpty
            ? null
            : () async {
                final chosen = await showAccountPickerSheet(
                  context,
                  accounts: accounts,
                  selectedId: id,
                );
                if (chosen == null) return;
                await ref
                    .read(settingsRepositoryProvider)
                    .setDefaultAccountId(chosen);
              },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              IconCircle(
                icon: Icons.account_balance_wallet_rounded,
                color: p.a1,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.settingsDefaultAccount,
                  style: TextStyle(fontSize: 15, color: p.ink),
                ),
              ),
              Text(
                name,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Accueil ouvert sur": all accounts or the default account.
class _HomeFilterRow extends ConsumerWidget {
  const _HomeFilterRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final current =
        ref.watch(homeAccountFilterSettingProvider).value ??
        HomeAccountFilter.all;
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsHomeFilter,
            style: TextStyle(fontSize: 15, color: p.ink),
          ),
          const SizedBox(height: 10),
          SizedBox(
            key: const Key('settings.homeFilter'),
            child: SegmentedToggle(
              labels: [
                l10n.settingsHomeFilterAll,
                l10n.settingsHomeFilterDefault,
              ],
              selected: current == HomeAccountFilter.all ? 0 : 1,
              onSelect: (i) => ref
                  .read(settingsRepositoryProvider)
                  .setHomeAccountFilter(
                    i == 0
                        ? HomeAccountFilter.all
                        : HomeAccountFilter.defaultAccount,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bank access: status of the key and application id, with its action.
class _BankAccessCard extends ConsumerWidget {
  const _BankAccessCard();

  Future<void> _renew(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(bankConnectionProvider).renew();
      ref.invalidate(bankValidUntilProvider);
      ref.invalidate(bankAccessExpiredProvider);
    } on BudgetError {
      if (context.mounted) {
        showAppToast(
          context,
          l10n.bankConnectError,
          kind: AppToastKind.warning,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final status =
        ref.watch(bankAccessStatusProvider).value ??
        BankAccessStatus.notConfigured;
    final validUntil = ref.watch(bankValidUntilProvider).value;
    final expired = ref.watch(bankAccessExpiredProvider).value ?? false;
    final label = switch (status) {
      BankAccessStatus.notConfigured => l10n.settingsNotConfigured,
      BankAccessStatus.configured => l10n.settingsBankConfigured,
      BankAccessStatus.keyInvalidated => l10n.settingsBankKeyInvalidated,
    };
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconCircle(icon: Icons.account_balance_rounded, color: p.a2),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.settingsBankAccess,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              ),
              Text(
                label,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (status != BankAccessStatus.keyInvalidated &&
              (ref.watch(bankAppIdSetProvider).value ?? false)) ...[
            if (validUntil == null)
              TextButton(
                key: const Key('settings.bank.add'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AddBankScreen(),
                  ),
                ),
                child: Text(l10n.settingsBankAdd),
              )
            else ...[
              Text(
                expired
                    ? l10n.settingsBankExpired
                    : l10n.settingsBankActive(
                        DateFormat.yMMMMd(
                          Localizations.localeOf(context).languageCode,
                        ).format(validUntil.toLocal()),
                      ),
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
              TextButton(
                key: const Key('settings.bank.renew'),
                onPressed: () => _renew(context, ref),
                child: Text(l10n.settingsBankRenew),
              ),
            ],
          ],
          if (status == BankAccessStatus.notConfigured)
            TextButton(
              key: const Key('settings.bank.configure'),
              onPressed: () => showBankAccessSheet(context),
              child: Text(l10n.settingsBankConfigure),
            )
          else
            TextButton(
              key: const Key('settings.bank.regenerate'),
              onPressed: () async {
                final done = await confirmRegenerateKey(context, ref);
                if (done && context.mounted) {
                  await showBankAccessSheet(context, keyGenerated: true);
                }
              },
              child: Text(l10n.settingsBankRegenerate),
            ),
          TextButton(
            key: const Key('settings.bankHelp'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const BankHelpScreen()),
            ),
            child: Text(l10n.settingsBankHelp),
          ),
        ],
      ),
    );
  }
}
