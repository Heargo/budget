import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/accounts.dart';
import '../../../application/categories.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/color_ref.dart';
import '../../../domain/model/joint_people.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/bottom_sheet_scaffold.dart';
import '../../widgets/color_row.dart';
import '../../widgets/custom_color_dialog.dart';
import '../../widgets/done_by.dart';
import '../../widgets/field_decoration.dart';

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
  late final _myName = TextEditingController(text: _personName(me: true));
  late final _otherName = TextEditingController(text: _personName(me: false));

  String? _personName({required bool me}) {
    final account = widget.account;
    if (account == null) return null;
    final joint = jointPeopleOf(account);
    return joint.people.where((p) => (p.id == joint.me) == me).first.name;
  }

  @override
  void dispose() {
    _myName.dispose();
    _otherName.dispose();
    _name.dispose();
    _shortName.dispose();
    _number.dispose();
    _balance.dispose();
    _budget.dispose();
    super.dispose();
  }

  /// Turning a mode on leaves the other; both off is a current account.
  void _setKind(AccountKind kind, bool on) =>
      setState(() => _kind = on ? kind : AccountKind.current);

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
          myName: _myName.text,
          otherName: _otherName.text,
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
          myName: _myName.text,
          otherName: _otherName.text,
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
            _KindSwitch(
              key: const Key('account.savings'),
              title: l10n.savingsAccountTitle,
              hint: l10n.savingsAccountHint,
              value: _kind == AccountKind.savings,
              onChanged: (on) => _setKind(AccountKind.savings, on),
            ),
            const SizedBox(height: 12),
            _JointSection(
              joint: _kind == AccountKind.joint,
              onChanged: (on) => _setKind(AccountKind.joint, on),
              myName: _myName,
              otherName: _otherName,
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

/// One mode of the account: its switch, name and what it does.
class _KindSwitch extends StatelessWidget {
  const _KindSwitch({
    super.key,
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.bg,
      borderRadius: BorderRadius.circular(20),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
        value: value,
        onChanged: onChanged,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: p.ink,
          ),
        ),
        subtitle: Text(
          hint,
          style: TextStyle(fontSize: 11, color: p.textSecondary),
        ),
      ),
    );
  }
}

/// The « Compte joint » switch and, when on, the names of the two persons.
class _JointSection extends StatelessWidget {
  const _JointSection({
    required this.joint,
    required this.onChanged,
    required this.myName,
    required this.otherName,
  });

  final bool joint;
  final ValueChanged<bool> onChanged;
  final TextEditingController myName;
  final TextEditingController otherName;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return Material(
      color: p.bg,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          _KindSwitch(
            key: const Key('account.joint'),
            title: l10n.jointAccountTitle,
            hint: l10n.jointAccountHint,
            value: joint,
            onChanged: onChanged,
          ),
          if (joint)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
              child: Column(
                children: [
                  _field(context, 'me', myName, l10n.personMe, p.ink),
                  const SizedBox(height: 8),
                  _field(
                    context,
                    'other',
                    otherName,
                    l10n.personOther,
                    p.accent,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _field(
    BuildContext context,
    String who,
    TextEditingController controller,
    String label,
    Color color,
  ) {
    final p = context.palette;
    return TextField(
      key: Key('account.person.$who'),
      controller: controller,
      maxLength: 20,
      textCapitalization: TextCapitalization.words,
      decoration: fieldDecoration(p, label).copyWith(
        counterText: '',
        fillColor: p.card,
        filled: true,
        prefixIcon: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) => ExcludeSemantics(
              child: PersonDot(
                name: controller.text.trim().isEmpty ? label : controller.text,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
