import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/entry.dart';
import '../../../domain/model/category.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';

const _defaultExpenseId = 'cat-misc';
const _defaultIncomeId = 'cat-other-income';

/// Asks to confirm the balance adjustment of [amount]; resolves to the id of
/// the chosen category, or null when cancelled.
Future<String?> showGapAdjustDialog(
  BuildContext context, {
  required Money amount,
}) => showDialog<String>(
  context: context,
  builder: (_) => _AdjustDialog(amount: amount),
);

class _AdjustDialog extends ConsumerStatefulWidget {
  const _AdjustDialog({required this.amount});

  final Money amount;

  @override
  ConsumerState<_AdjustDialog> createState() => _AdjustDialogState();
}

class _AdjustDialogState extends ConsumerState<_AdjustDialog> {
  String? _chosen;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final expense = widget.amount.cents < 0;
    final categories = [
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (!c.archived &&
            c.type == (expense ? CategoryType.expense : CategoryType.income))
          c,
    ];
    final preferred = expense ? _defaultExpenseId : _defaultIncomeId;
    final selected =
        _chosen ??
        (categories.any((c) => c.id == preferred)
            ? preferred
            : categories.firstOrNull?.id);
    return AlertDialog(
      title: Text(l10n.gapAdjustTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.gapAdjustBody(widget.amount.format(locale, signed: true)),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.gapAdjustCategory,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final c in categories)
                  ChoiceChip(
                    label: Text(c.name),
                    selected: c.id == selected,
                    onSelected: (_) => setState(() => _chosen = c.id),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: p.ink,
          ),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.gapAdjustCancel),
        ),
        FilledButton(
          key: const Key('gap.adjust.confirm'),
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            backgroundColor: p.ink,
            foregroundColor: p.card,
          ),
          onPressed: selected == null
              ? null
              : () => Navigator.of(context).pop(selected),
          child: Text(l10n.gapAdjustConfirm),
        ),
      ],
    );
  }
}
