import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import 'amount_input_logic.dart';

/// Amount keypad and Save button of the Add screen.
class AmountKeypad extends StatelessWidget {
  const AmountKeypad({super.key, required this.onKey, required this.onSave});

  /// Null makes the digits inert (amount fixed by the bank).
  final ValueChanged<AmountKey>? onKey;

  /// Null disables the Save button (write in progress).
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    // Mockup: 3 columns, 8 px gaps, 46 px tall rounded-rectangle keys.
    Widget key(Widget child, AmountKey k, {String? label}) => Expanded(
      child: Tooltip(
        message: label ?? '',
        child: Semantics(
          button: true,
          label: label,
          child: Material(
            color: p.bg,
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onKey == null ? null : () => onKey!(k),
              child: SizedBox(height: 46, child: Center(child: child)),
            ),
          ),
        ),
      ),
    );
    const gap = SizedBox(width: 8);
    TextStyle keyStyle() =>
        TextStyle(fontSize: 20, fontWeight: FontWeight.w500, color: p.ink);
    Widget digit(int n) =>
        key(Text('$n', style: keyStyle()), AmountKey.digit(n));
    Widget row(List<Widget> keys) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [keys[0], gap, keys[1], gap, keys[2]]),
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
            key(Text(',', style: keyStyle()), AmountKey.comma),
            digit(0),
            key(
              Icon(Icons.backspace_outlined, color: p.ink, size: 22),
              AmountKey.delete,
              label: l10n.deleteKeyTooltip,
            ),
          ]),
          const SizedBox(height: 2),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              key: const Key('add.save'),
              onPressed: onSave,
              style: FilledButton.styleFrom(
                backgroundColor: p.ink,
                foregroundColor: p.card,
                shape: const StadiumBorder(),
              ),
              child: Text(
                l10n.saveButton,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
