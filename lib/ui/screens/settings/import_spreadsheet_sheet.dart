import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/categories.dart';
import '../../../application/entry.dart';
import '../../../application/import.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';

/// "Importer depuis une autre app": picks a file, previews it, lets the user adjust
/// the matches, imports.
Future<void> showImportSpreadsheetSheet(BuildContext context) {
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ImportSheet(
      onImported: (count) {
        navigator.popUntil((route) => route.isFirst);
        messenger.showSnackBar(SnackBar(content: Text(l10n.importDone(count))));
      },
    ),
  );
}

String _reason(AppLocalizations l10n, String reason) {
  if (reason == 'invalid date') return l10n.importReasonDate;
  if (reason == 'invalid amount') return l10n.importReasonAmount;
  if (reason == 'amount must be positive') return l10n.importReasonPositive;
  const missing = 'missing ';
  if (reason.startsWith(missing)) {
    return l10n.importReasonMissing(reason.substring(missing.length));
  }
  const currency = 'unsupported currency ';
  if (reason.startsWith(currency)) {
    return l10n.importReasonCurrency(reason.substring(currency.length));
  }
  return reason;
}

class _ImportSheet extends ConsumerStatefulWidget {
  const _ImportSheet({required this.onImported});

  final void Function(int count) onImported;

  @override
  ConsumerState<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends ConsumerState<_ImportSheet> {
  final Map<String, String?> _accounts = {};
  final Map<String, String?> _categories = {};
  bool _skipEntered = true;
  bool _adjustOpening = false;
  bool _includeDisabled = false;
  bool _rejectedOpen = false;
  bool _busy = false;

  Future<void> _import(ImportSession session) async {
    setState(() => _busy = true);
    final useCaseRef = ref.read(useCaseRefProvider);
    final preview = session.preview;
    final legacy = session.legacy;
    final ImportResult result;
    if (preview != null) {
      result = await applyImport(
        useCaseRef,
        preview,
        ImportChoices(
          accounts: _accounts,
          categories: _categories,
          skipAlreadyEntered: _skipEntered,
        ),
      );
    } else if (legacy != null) {
      result = await applyLegacyImport(
        useCaseRef,
        legacy,
        LegacyImportChoices(
          accounts: _accounts,
          categories: _categories,
          adjustOpeningBalance: _adjustOpening,
          includeDisabledScheduled: _includeDisabled,
        ),
      );
    } else {
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onImported(result.imported);
  }

  /// Opens the list of choices; the result is `(chosen id or null for new)`.
  Future<(String?,)?> _choose({
    required List<(String, String)> existing,
    required String newLabel,
    required String? current,
  }) {
    final p = context.palette;
    return showModalBottomSheet<(String?,)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => BottomSheetScaffold(
        title: newLabel,
        child: SingleChildScrollView(
          child: Column(
            children: [
              for (final (id, name) in existing)
                _ChoiceTile(
                  tileKey: Key('import.choice.$id'),
                  label: name,
                  selected: id == current,
                  onTap: () => Navigator.of(context).pop((id,)),
                ),
              _ChoiceTile(
                tileKey: const Key('import.choice.new'),
                label: newLabel,
                selected: current == null,
                color: p.accent,
                onTap: () => Navigator.of(context).pop((null,)),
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
    final locale = Localizations.localeOf(context).languageCode;
    ref.listen(importSessionProvider, (_, next) {
      if (next.hasValue && next.value == null) Navigator.of(context).pop();
    });
    final session = ref.watch(importSessionProvider);
    final data = session.value;
    final preview = data?.preview;
    final legacy = data?.legacy;
    final file = preview?.file;
    final accounts = ref.watch(accountsProvider).value ?? const [];
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final accountNames = {for (final a in accounts) a.id: a.name};
    final categoryNames = {for (final c in categories) c.id: c.name};
    final count =
        preview?.rowsToImport(
          ImportChoices(
            accounts: _accounts,
            categories: _categories,
            skipAlreadyEntered: _skipEntered,
          ),
        ) ??
        legacy?.rowsToImport(_accounts) ??
        0;
    final accountKeys = [
      ...?file?.accounts.keys,
      ...?legacy?.accountMatches.keys,
    ];
    final categoryKeys = [
      ...?file?.categories.keys,
      ...?legacy?.categoryMatches.keys,
    ];
    final errors = file?.errors ?? legacy?.backup.errors ?? const [];

    String? matchedAccount(String name) => _accounts.containsKey(name)
        ? _accounts[name]
        : (preview?.accountMatches[name] ?? legacy?.accountMatches[name]);
    String? matchedCategory(String name) => _categories.containsKey(name)
        ? _categories[name]
        : (preview?.categoryMatches[name] ?? legacy?.categoryMatches[name]);

    String period(DateTime? from, DateTime? to) {
      final format = DateFormat.yMMMd(locale);
      if (from == null || to == null) return '';
      return l10n.importPeriod(format.format(from), format.format(to));
    }

    Widget matchRow({
      required Key rowKey,
      required String fileName,
      required String shown,
      required VoidCallback onTap,
    }) => InkWell(
      key: rowKey,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Text(
                fileName,
                style: TextStyle(fontSize: 14, color: p.ink),
              ),
            ),
            Icon(Icons.arrow_forward_rounded, size: 16, color: p.textSecondary),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                shown,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.textSecondary),
          ],
        ),
      ),
    );

    Widget card(List<Widget> children) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(children: children),
    );

    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: p.textSecondary,
        ),
      ),
    );

    return BottomSheetScaffold(
      title: l10n.importTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (session.hasError)
              Container(
                key: const Key('import.error'),
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  l10n.importUnreadable,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                  ),
                ),
              )
            else if (data == null || (preview == null && legacy == null))
              const Center(child: CircularProgressIndicator())
            else ...[
              Text(
                data.fileName,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.importSummary(
                  file?.expenses.length ?? legacy?.expenses ?? 0,
                  file?.incomes.length ?? legacy?.incomes ?? 0,
                  file?.transfers.length ?? legacy?.transfers ?? 0,
                ),
                style: TextStyle(fontSize: 14, color: p.ink),
              ),
              KeyedSubtree(
                key: const Key('import.period'),
                child: Text(
                  period(file?.from ?? legacy?.from, file?.to ?? legacy?.to),
                  style: TextStyle(fontSize: 13, color: p.textSecondary),
                ),
              ),
              if (legacy != null) ...[
                if (legacy.scheduled > 0)
                  KeyedSubtree(
                    key: const Key('import.scheduled'),
                    child: Text(
                      l10n.importScheduled(
                        legacy.scheduledCount(
                          includeDisabled: _includeDisabled,
                        ),
                      ),
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                  ),
                if (legacy.hasDisabledScheduled)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.importIncludeDisabled,
                          style: TextStyle(fontSize: 14, color: p.ink),
                        ),
                      ),
                      Switch(
                        key: const Key('import.includeDisabled'),
                        value: _includeDisabled,
                        onChanged: (v) => setState(() => _includeDisabled = v),
                      ),
                    ],
                  ),
                if (legacy.uncategorized > 0)
                  KeyedSubtree(
                    key: const Key('import.uncategorized'),
                    child: Text(
                      l10n.importUncategorized(legacy.uncategorized),
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                  ),
                if (legacy.alreadyImported > 0)
                  KeyedSubtree(
                    key: const Key('import.alreadyImported'),
                    child: Text(
                      l10n.importAlreadyImported(legacy.alreadyImported),
                      style: TextStyle(fontSize: 13, color: p.textSecondary),
                    ),
                  ),
              ],
              title(l10n.importAccountsTitle),
              card([
                for (final name in accountKeys)
                  matchRow(
                    rowKey: Key('import.account.$name'),
                    fileName: name,
                    shown: () {
                      final id = matchedAccount(name);
                      return id == null
                          ? l10n.importNewAccount
                          : accountNames[id] ?? id;
                    }(),
                    onTap: () async {
                      final current = matchedAccount(name);
                      final picked = await _choose(
                        existing: [for (final a in accounts) (a.id, a.name)],
                        newLabel: l10n.importNewAccount,
                        current: current,
                      );
                      if (picked != null) {
                        setState(() => _accounts[name] = picked.$1);
                      }
                    },
                  ),
              ]),
              title(l10n.importCategoriesTitle),
              card([
                for (final name in categoryKeys)
                  matchRow(
                    rowKey: Key('import.category.$name'),
                    fileName: name,
                    shown: () {
                      final id = matchedCategory(name);
                      return id == null
                          ? l10n.importNewCategory
                          : categoryNames[id] ?? id;
                    }(),
                    onTap: () async {
                      final current = matchedCategory(name);
                      final isExpense = file != null
                          ? file.expenses.any((e) => e.category == name)
                          : !(legacy?.isIncomeCategory(name) ?? false);
                      final type = isExpense
                          ? CategoryType.expense
                          : CategoryType.income;
                      final picked = await _choose(
                        existing: [
                          for (final c in categories)
                            if (c.type == type && !c.archived) (c.id, c.name),
                        ],
                        newLabel: l10n.importNewCategory,
                        current: current,
                      );
                      if (picked != null) {
                        setState(() => _categories[name] = picked.$1);
                      }
                    },
                  ),
              ]),
              if (preview != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.importSkipEntered(
                          preview.alreadyEnteredFor(_accounts),
                        ),
                        style: TextStyle(fontSize: 14, color: p.ink),
                      ),
                    ),
                    Switch(
                      key: const Key('import.skipEntered'),
                      value: _skipEntered,
                      onChanged: (v) => setState(() => _skipEntered = v),
                    ),
                  ],
                ),
              ],
              if (legacy != null) ...[
                for (final name in accountKeys)
                  if (legacy.balanceGapFor(name, _accounts) case final gap?)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: KeyedSubtree(
                        key: Key('import.balanceGap.$name'),
                        child: Text(
                          '$name · ${l10n.importBalanceGap(Money(gap.legacyBalance).format(locale), Money(gap.balanceAfterImport).format(locale))}',
                          style: TextStyle(
                            fontSize: 13,
                            color: p.textSecondary,
                          ),
                        ),
                      ),
                    ),
                if (accountKeys.any(
                  (name) => legacy.balanceGapFor(name, _accounts) != null,
                ))
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.importAdjustOpening,
                          style: TextStyle(fontSize: 14, color: p.ink),
                        ),
                      ),
                      Switch(
                        key: const Key('import.adjustOpening'),
                        value: _adjustOpening,
                        onChanged: (v) => setState(() => _adjustOpening = v),
                      ),
                    ],
                  ),
              ],
              if (errors.isNotEmpty) ...[
                const SizedBox(height: 8),
                InkWell(
                  key: const Key('import.rejected'),
                  onTap: () => setState(() => _rejectedOpen = !_rejectedOpen),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.importRejected(errors.length),
                                style: TextStyle(fontSize: 14, color: p.ink),
                              ),
                            ),
                            Icon(
                              _rejectedOpen
                                  ? Icons.expand_less_rounded
                                  : Icons.expand_more_rounded,
                              color: p.textSecondary,
                            ),
                          ],
                        ),
                      ),
                      if (_rejectedOpen)
                        for (final e in errors)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '${e.ref} · ${_reason(l10n, e.reason)}',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textSecondary,
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      key: const Key('import.cancel'),
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(l10n.cancelButton),
                    ),
                  ),
                ),
                if (data != null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 52,
                      child: FilledButton(
                        key: const Key('import.confirm'),
                        onPressed: _busy || count == 0
                            ? null
                            : () => _import(data),
                        child: Text(l10n.importAction(count)),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    required this.tileKey,
    required this.label,
    required this.selected,
    required this.onTap,
    this.color,
  });

  final Key tileKey;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      key: tileKey,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color ?? p.ink,
                ),
              ),
            ),
            if (selected) Icon(Icons.check_rounded, color: p.ink),
          ],
        ),
      ),
    );
  }
}
