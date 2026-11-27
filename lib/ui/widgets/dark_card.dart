import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

/// Black rounded card (white text).
class DarkCard extends StatelessWidget {
  const DarkCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DefaultTextStyle.merge(
      style: TextStyle(color: p.card),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: p.ink,
          borderRadius: BorderRadius.circular(28),
        ),
        child: child,
      ),
    );
  }
}
