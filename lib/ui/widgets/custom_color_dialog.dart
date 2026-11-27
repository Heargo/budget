import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../theme/palettes.dart';

/// Parses `#RRGGBB` / `RRGGBB` to an opaque ARGB value; null if invalid.
int? parseHexColor(String input) {
  final hex = input.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) return null;
  return 0xFF000000 | int.parse(hex, radix: 16);
}

class CustomColorDialog extends StatefulWidget {
  const CustomColorDialog({super.key, this.initial});

  final int? initial;

  @override
  State<CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<CustomColorDialog> {
  late final _code = TextEditingController(
    text: widget.initial == null
        ? ''
        : '#${(widget.initial! & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
  );

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final argb = parseHexColor(_code.text);
    return AlertDialog(
      title: Text(l10n.customColorTooltip),
      content: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: argb == null ? null : Color(argb),
              border: Border.all(color: context.palette.textSecondary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: _code,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.colorCodeLabel,
                hintText: '#FF8800',
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancelButton),
        ),
        TextButton(
          onPressed: argb == null
              ? null
              : () => Navigator.of(context).pop(argb),
          child: Text(l10n.okButton),
        ),
      ],
    );
  }
}
