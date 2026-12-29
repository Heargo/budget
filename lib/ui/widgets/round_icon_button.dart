import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

/// A 48 dp round icon button with a tooltip and button semantics.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.color,
    required this.tooltip,
    this.semanticLabel,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String tooltip;

  /// Spoken label when it must differ from the [tooltip].
  final String? semanticLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: semanticLabel ?? tooltip,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            child: Icon(icon, size: 22, color: context.palette.ink),
          ),
        ),
      ),
    );
  }
}
