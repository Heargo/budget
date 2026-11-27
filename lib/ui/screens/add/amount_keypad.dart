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
    Widget key(Widget child, AmountKey k, {String? label}) => Expanded(
      child: Center(
        child: Tooltip(
          message: label ?? '',
          child: Semantics(
            button: true,
            label: label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onKey == null ? null : () => onKey!(k),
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
