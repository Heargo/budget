import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

/// Rounded card filled with a pastel [color] (defaults to the palette's `a1`).
class PastelCard extends StatelessWidget {
  const PastelCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DefaultTextStyle.merge(
      style: TextStyle(color: p.ink),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: color ?? p.a1,
          borderRadius: BorderRadius.circular(28),
        ),
        child: child,
      ),
    );
  }
}
