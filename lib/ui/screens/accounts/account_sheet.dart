import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/accounts.dart';
import '../../../application/categories.dart';
import '../../../application/gap_review.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/color_ref.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/color_row.dart';
import '../../widgets/custom_color_dialog.dart';
import '../../widgets/field_decoration.dart';
import '../../widgets/segmented_toggle.dart';
import '../gap/gap_screen.dart';

/// Opens the account form: empty to add, prefilled with [account] and its
/// [balance] to edit.
Future<void> showAccountSheet(
  BuildContext context, {
  Account? account,
  Money? balance,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _AccountSheet(account: account, balance: balance),
);

class _AccountSheet extends ConsumerStatefulWidget {
  const _AccountSheet({this.account, this.balance});

  final Account? account;
  final Money? balance;

  @override
  ConsumerState<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState extends ConsumerState<_AccountSheet> {
  late final _name = TextEditingController(text: widget.account?.name);
  late final _shortName = TextEditingController(
    text: widget.account?.shortName,
  );
  late final _number = TextEditingController(text: widget.account?.number);
  late final _balance = TextEditingController(
    text: widget.balance == null ? '' : formatEuroInput(widget.balance!.cents),
  );
  late AccountKind _kind = widget.account?.kind ?? AccountKind.current;
  late ColorRef _color = widget.account?.colorRef ?? const ColorRef.palette(0);
  late int? _customArgb = widget.account?.colorRef.argb;
  bool _nameMissing = false;
  late final _budget = TextEditingController(
    text: switch (widget.account?.monthlyBudget) {
      final b? => formatEuroInput(b.cents),
      null => '',
    },
  );
  bool _budgetInvalid = false;
  bool _balanceInvalid = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _shortName.dispose();
    _number.dispose();
    _balance.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickCustom() async {
    final argb = await showDialog<int>(
      context: context,
      builder: (_) => CustomColorDialog(initial: _customArgb),
    );
    if (argb == null) return;
    setState(() {
      _customArgb = argb;
      _color = ColorRef.custom(argb);
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_name.text.trim().isEmpty) {
      setState(() => _nameMissing = true);
      return;
    }
    final balanceText = _balance.text.trim();
    final balanceCents = balanceText.isEmpty
        ? 0
        : parseBalanceCents(balanceText);
    if (balanceCents == null) {
      setState(() => _balanceInvalid = true);
      return;
    }
    final budgetText = _budget.text.trim();
    if (budgetText.isNotEmpty && parseBudgetCents(budgetText) == null) {
      setState(() => _budgetInvalid = true);
      return;
    }
    _saving = true;
    final navigator = Navigator.of(context);
    final ref = this.ref.read(useCaseRefProvider);
    final cents = Money(balanceCents);
    final shortName = _shortName.text.trim().isEmpty
        ? _name.text
        : _shortName.text;
    try {
      final existing = widget.account;
      if (existing == null) {
        await addAccount(
          ref,
          name: _name.text,
          shortName: shortName,
          kind: _kind,
          number: _number.text,
          colorRef: _color,
          currentBalance: cents,
          monthlyBudget: budgetText,
        );
      } else {
        await updateAccount(
          ref,
          id: existing.id,
          name: _name.text,
          shortName: shortName,
          kind: _kind,
          number: _number.text,
          colorRef: _color,
          currentBalance: cents,
          monthlyBudget: budgetText,
        );
      }
      navigator.pop();
    } finally {
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final sectionStyle = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: p.textSecondary,
    );
    return BottomSheetScaffold(
      title: widget.account == null
          ? l10n.newAccountTitle
          : l10n.editAccountTitle,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) {
                if (_nameMissing) setState(() => _nameMissing = false);
              },
              decoration: fieldDecoration(p, l10n.nameLabel),
            ),
            if (_nameMissing)
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 4),
                child: Text(
                  l10n.accountNameRequired,
                  style: TextStyle(fontSize: 12, color: p.negative),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _shortName,
              textCapitalization: TextCapitalization.sentences,
              decoration: fieldDecoration(p, l10n.shortNameLabel),
            ),
            const SizedBox(height: 16),
            SegmentedToggle(
              labels: [
                l10n.accountKindCurrent,
                l10n.accountKindJoint,
                l10n.accountKindSavings,
              ],
              selected: _kind.index,
              onSelect: (i) => setState(() => _kind = AccountKind.values[i]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _number,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: fieldDecoration(
                p,
                l10n.accountDigitsLabel,
              ).copyWith(counterText: ''),
            ),
            const SizedBox(height: 16),
            Text(l10n.colorSection, style: sectionStyle),
            const SizedBox(height: 8),
            ColorRow(
              selected: _color,
              customArgb: _customArgb,
              tooltipOf: l10n.colorTooltip,
              customTooltip: l10n.customColorTooltip,
              onSelect: (c) => setState(() => _color = c),
              onCustom: _pickCustom,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _balance,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              onChanged: (_) {
                if (_balanceInvalid) setState(() => _balanceInvalid = false);
              },
              decoration: fieldDecoration(p, l10n.currentBalanceLabel).copyWith(
                suffixText: l10n.euroSuffix,
                errorText: _balanceInvalid ? l10n.invalidAmount : null,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _budget,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) {
                if (_budgetInvalid) setState(() => _budgetInvalid = false);
              },
              decoration: fieldDecoration(p, l10n.monthlyBudgetLabel).copyWith(
                suffixText: l10n.perMonthSuffix,
                errorText: _budgetInvalid ? l10n.invalidAmount : null,
              ),
            ),
            if (widget.account case final account?
                when (ref.watch(linkedAccountIdsProvider).value ?? const [])
                    .contains(account.id)) ...[
              const SizedBox(height: 12),
              TextButton(
                key: const Key('account.pointWithBank'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () {
                  final navigator = Navigator.of(context);
                  navigator.pop();
                  navigator.push(
                    MaterialPageRoute<void>(
                      builder: (_) => GapScreen(accountId: account.id),
                    ),
                  );
                },
                child: Text(l10n.accountPointWithBank),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: _save,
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
      ),
    );
  }
}
