import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _ink = Color(0xFF141416);

/// Black rounded cards: a Container filled with `ink` and radius 28 (the old
/// DarkCard look), found without depending on that widget.
Finder blackCards() => find.byWidgetPredicate((w) {
  if (w is! Container) return false;
  final d = w.decoration;
  return d is BoxDecoration &&
      d.color == _ink &&
      d.borderRadius == BorderRadius.circular(28);
});
