import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/entry.dart';
import '../../../application/gap_review.dart';
import '../../../application/sync.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/category.dart';
import '../../../domain/reconciliation/reconciliation.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/account_picker_sheet.dart';
import '../../widgets/operation_dialogs.dart';
import 'gap_category_sheet.dart';
import 'gap_logic.dart';

/// Runs an action of the review, with a progress indicator meanwhile.
typedef GapRun = Future<void> Function(Future<void> Function());

/// Reports the outcome of an action, from the screen (the card may be gone).
typedef GapToast = void Function(String message, {bool warning});

/// A button of a line card, sharing the row evenly.
Widget gapButton(
  BuildContext context,
  String label,
  VoidCallback? onTap, {
  bool primary = false,
  VoidCallback? onLongPress,
  Key? key,
}) {
  final p = context.palette;
  const size = Size(48, 48);
  final child = FittedBox(fit: BoxFit.scaleDown, child: Text(label));
  return Expanded(
    child: primary
        ? FilledButton(
            key: key,
            style: FilledButton.styleFrom(
              minimumSize: size,
              backgroundColor: p.ink,
              foregroundColor: p.card,
            ),
            onPressed: onTap,
            onLongPress: onLongPress,
            child: child,
          )
        : OutlinedButton(
            key: key,
            style: OutlinedButton.styleFrom(
              minimumSize: size,
              foregroundColor: p.ink,
              side: BorderSide(color: p.outline),
            ),
            onPressed: onTap,
            child: child,
          ),
  );
}

/// The buttons that settle one line of the review.
class GapLineActions extends ConsumerStatefulWidget {
  const GapLineActions({
    super.key,
    required this.line,
    required this.accountId,
    required this.locale,
    required this.notifier,
    required this.run,
    required this.toast,
    required this.onPick,
  });

  final GapLine line;
  final String accountId;
  final String locale;
  final GapReviewNotifier notifier;
  final GapRun run;
  final GapToast toast;

  /// Starts the selection of the line to match this one with.
  final ValueChanged<GapLine> onPick;

  @override
  ConsumerState<GapLineActions> createState() => _GapLineActionsState();
}

class _GapLineActionsState extends ConsumerState<GapLineActions> {
  /// The category the user chose instead of the proposed one.
  Category? _chosen;

  GapLine get _line => widget.line;

  List<Category> _categories() =>
      (ref.read(categoriesProvider).value ?? const <Category>[]).where((c) {
        final bank = _line.bank;
        if (bank == null) return false;
        final type = bank.amount.cents < 0
            ? CategoryType.expense
            : CategoryType.income;
        return c.type == type && !c.archived;
      }).toList();

  Category? _category() {
    final bank = _line.bank;
    if (bank == null) return null;
    return _chosen ??
        proposedCategory(
          bank,
          ref.read(rulesProvider).value ?? const [],
          ref.read(categoriesProvider).value ?? const [],
        );
  }

  Future<Category?> _askCategory(Category? current) => showGapCategorySheet(
    context,
    categories: _categories(),
    selected: current,
  );

  Future<void> _changeCategory() async {
    final picked = await _askCategory(_category());
    if (picked != null && mounted) setState(() => _chosen = picked);
  }

  Future<void> _add() async {
    final bank = _line.bank;
    if (bank == null) return;
    final l10n = AppLocalizations.of(context);
    final category = _category() ?? await _askCategory(null);
    if (category == null) return;
    await widget.run(() => widget.notifier.addFromBank(bank, category.id));
    widget.toast(
      l10n.gapToastAdded(bankDisplayName(bank.rawLabel), category.name),
    );
  }

  Future<void> _move() async {
    final entry = _line.entry;
    if (entry == null) return;
    final l10n = AppLocalizations.of(context);
    final accounts = (ref.read(accountsProvider).value ?? const <Account>[])
        .where((a) => a.id != widget.accountId)
        .toList();
    final id = await showAccountPickerSheet(
      context,
      accounts: accounts,
      selectedId: null,
    );
    if (id == null) return;
    final target = accounts.firstWhere((a) => a.id == id);
    try {
      await widget.run(() => widget.notifier.moveToAccount(entry, id));
      widget.toast(l10n.gapToastMoved(target.name));
    } on TransferLegConflict {
      widget.toast(l10n.gapMoveConflict, warning: true);
    }
  }

  Future<void> _delete() async {
    final entry = _line.entry;
    if (entry == null) return;
    final l10n = AppLocalizations.of(context);
    if (!await confirmDeleteOperation(context, entry)) return;
    await widget.run(() => widget.notifier.delete(entry));
    widget.toast(l10n.gapToastDeleted);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    ref
      ..watch(rulesProvider)
      ..watch(categoriesProvider);
    final line = _line;
    final entry = line.entry;
    final bank = line.bank;
    const gap = SizedBox(width: 8);

    Widget associate() =>
        gapButton(context, l10n.gapActionAssociate, () => widget.onPick(line));

    Widget associateOther() => gapButton(
      context,
      l10n.gapActionAssociateOther,
      () => widget.onPick(
        GapLine(
          kind: line.kind,
          key: entry!.id,
          day: DateTime(entry.date.year, entry.date.month, entry.date.day),
          entry: entry,
        ),
      ),
    );

    final buttons = switch (line.kind) {
      GapLineKind.toConfirm when entry != null && bank != null => [
        gapButton(
          context,
          l10n.gapConfirm,
          () => widget.run(() => widget.notifier.confirm(entry, bank)),
          primary: true,
        ),
        gap,
        gapButton(
          context,
          l10n.gapReject,
          () => widget.run(() => widget.notifier.reject(entry, bank)),
        ),
      ],
      GapLineKind.pointed when entry != null && bank != null => [
        gapButton(
          context,
          l10n.gapUnlink,
          () => widget.run(() => widget.notifier.unlink(entry, bank)),
        ),
        gap,
        associateOther(),
      ],
      GapLineKind.confirmed when entry != null => [associateOther()],
      GapLineKind.missing => [
        gapButton(
          context,
          l10n.gapActionAdd(_category()?.name ?? ''),
          _add,
          primary: true,
          onLongPress: _changeCategory,
          key: Key('gap.add.${line.key}'),
        ),
        IconButton(
          key: Key('gap.category.${line.key}'),
          tooltip: l10n.gapCategorySheetTitle,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          color: p.ink,
          onPressed: _changeCategory,
          icon: const Icon(Icons.expand_more_rounded),
        ),
        gap,
        associate(),
      ],
      GapLineKind.absent => [
        associate(),
        gap,
        gapButton(context, l10n.gapActionOtherAccount, _move),
        gap,
        gapButton(context, l10n.deleteButton, _delete),
      ],
      GapLineKind.pending => [associate()],
      _ => const <Widget>[],
    };
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Row(children: buttons);
  }
}
