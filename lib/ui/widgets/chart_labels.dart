import 'package:material_ui/material_ui.dart';

/// The size [text] takes in [style] on one line.
Size measureLabel(String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final size = painter.size;
  painter.dispose();
  return size;
}

/// Which of the label [rects] stay visible, in priority order: a label that
/// overlaps a visible, earlier one is hidden.
List<bool> visibleLabels(List<Rect> rects) {
  final shown = <Rect>[];
  return [
    for (final r in rects)
      if (shown.any((s) => s.overlaps(r)))
        false
      else
        (() {
          shown.add(r);
          return true;
        })(),
  ];
}
