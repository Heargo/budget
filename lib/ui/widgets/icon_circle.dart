import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

/// An icon on a round background (defaults to the palette's `a1`).
class IconCircle extends StatelessWidget {
  const IconCircle({
    super.key,
    required this.icon,
    this.color,
    this.iconColor,
    this.size = 44,
  });

  final IconData icon;
  final Color? color;
  final Color? iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color ?? p.a1, shape: BoxShape.circle),
      child: Icon(icon, size: size * 0.5, color: iconColor ?? p.ink),
    );
  }
}
