import 'package:material_ui/material_ui.dart';

import '../theme/palettes.dart';

/// How a legend entry is drawn: the look of the series it names.
enum ChartLegendMarker {
  solid,
  dotted,
  dashed,
  square,
  hatchedSquare,
  circle,
  outlinedCircle,
}

/// One legend entry: a marker, a label and an optional value.
class ChartLegendItem {
  const ChartLegendItem({
    required this.marker,
    required this.label,
    this.value,
    this.color,
    this.fill,
    this.entryKey,
    this.strokeWidth = 2.5,
    this.dash,
    this.selected = false,
    this.dimmed = false,
    this.onTap,
  });

  final ChartLegendMarker marker;
  final String label;
  final String? value;

  /// Marker colour; the palette's ink when null.
  final Color? color;

  /// Fill of an outlined marker; the card colour when null.
  final Color? fill;

  /// Key of the [ChartLegendEntry] drawn for a tappable item.
  final Key? entryKey;

  /// Stroke of a tappable item (see [ChartLegendEntry]).
  final double strokeWidth;
  final List<double>? dash;
  final bool selected;
  final bool dimmed;

  /// When set, the item is a button that puts its series forward.
  final VoidCallback? onTap;
}

/// The legend under a chart: two columns, a hairline above, each entry read
/// as "label, value".
class ChartLegend extends StatelessWidget {
  const ChartLegend({
    super.key = const Key('chart.legend'),
    required this.items,
  });

  final List<ChartLegendItem> items;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.ink.withValues(alpha: 0.1))),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: LayoutBuilder(
            builder: (context, box) {
              const gap = 16.0;
              final w = (box.maxWidth - gap) / 2;
              return Wrap(
                spacing: gap,
                runSpacing: 6,
                children: [
                  for (final item in items)
                    SizedBox(
                      width: _fits(context, item, w) ? w : box.maxWidth,
                      child: item.onTap == null
                          ? _Entry(item: item)
                          : ChartLegendEntry(
                              key: item.entryKey,
                              label: item.label,
                              value: item.value,
                              color: item.color ?? p.ink,
                              strokeWidth: item.strokeWidth,
                              dash: item.dash,
                              selected: item.selected,
                              dimmed: item.dimmed,
                              onTap: item.onTap!,
                            ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Whether the label and value of [item] fit in a column of [width].
bool _fits(BuildContext context, ChartLegendItem item, double width) {
  double measure(String text, FontWeight weight) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(fontSize: 11, fontWeight: weight),
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final result = painter.width;
    painter.dispose();
    return result;
  }

  // Marker (22) + gap (6), then the label and the value; a button also has
  // its padding and outline.
  final value = item.value;
  final used =
      (item.onTap == null ? 28 : 40) +
      measure(item.label, FontWeight.w400) +
      (value == null ? 0 : measure(value, FontWeight.w600) + 6);
  return used <= width;
}

/// A legend entry that is a button: it draws the stroke of its series
/// (colour, width, dash) and puts the series forward when touched.
class ChartLegendEntry extends StatelessWidget {
  const ChartLegendEntry({
    super.key,
    required this.label,
    this.value,
    required this.color,
    required this.strokeWidth,
    this.dash,
    required this.selected,
    required this.dimmed,
    required this.onTap,
  });

  final String label;
  final String? value;
  final Color color;
  final double strokeWidth;
  final List<double>? dash;
  final bool selected;
  final bool dimmed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final value = this.value;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: value == null ? label : '$label, $value',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.5 : 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 36),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? p.soft : null,
                border: Border.all(
                  color: selected ? p.ink : const Color(0x00000000),
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Row(
                  children: [
                    CustomPaint(
                      size: const Size(22, 12),
                      painter: _StrokePainter(color, strokeWidth, dash),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: p.textSecondary),
                      ),
                    ),
                    if (value != null)
                      Text(
                        value,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StrokePainter extends CustomPainter {
  const _StrokePainter(this.color, this.strokeWidth, this.dash);

  final Color color;
  final double strokeWidth;
  final List<double>? dash;

  @override
  void paint(Canvas canvas, Size size) {
    final dash = this.dash;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = (dash?.first ?? 2) <= 1 ? StrokeCap.round : StrokeCap.butt;
    final y = size.height / 2;
    if (dash == null) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    var x = 0.0;
    var i = 0;
    while (x < size.width) {
      final on = dash[i % dash.length];
      final end = x + on > size.width ? size.width : x + on;
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      x += on + dash[(i + 1) % dash.length];
      i += 2;
    }
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.color != color || old.strokeWidth != strokeWidth || old.dash != dash;
}

class _Entry extends StatelessWidget {
  const _Entry({required this.item});

  final ChartLegendItem item;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final value = item.value;
    return Semantics(
      container: true,
      label: value == null ? item.label : '${item.label}, $value',
      excludeSemantics: true,
      child: Row(
        children: [
          CustomPaint(
            size: const Size(22, 12),
            painter: _MarkerPainter(
              item.marker,
              item.color ?? p.ink,
              item.fill ?? p.card,
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: p.textSecondary),
            ),
          ),
          if (value != null)
            Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: p.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

class _MarkerPainter extends CustomPainter {
  const _MarkerPainter(this.marker, this.color, this.fill);

  final ChartLegendMarker marker;
  final Color color;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    void dashes(double on, double off) {
      for (var x = 0.0; x < size.width; x += on + off) {
        final end = x + on > size.width ? size.width : x + on;
        canvas.drawLine(Offset(x, y), Offset(end, y), paint);
      }
    }

    switch (marker) {
      case ChartLegendMarker.solid:
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      case ChartLegendMarker.dotted:
        paint.strokeWidth = 2;
        dashes(0.1, 4);
      case ChartLegendMarker.dashed:
        paint.strokeCap = StrokeCap.butt;
        dashes(5, 3);
      case ChartLegendMarker.square:
        final r = Rect.fromCenter(
          center: Offset(size.width / 2, y),
          width: 10,
          height: 10,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(2)),
          paint..style = PaintingStyle.fill,
        );
      case ChartLegendMarker.hatchedSquare:
        final r = Rect.fromCenter(
          center: Offset(size.width / 2, y),
          width: 10,
          height: 10,
        );
        canvas
          ..save()
          ..clipRRect(RRect.fromRectAndRadius(r, const Radius.circular(2)));
        paint.strokeWidth = 1.5;
        for (var d = -10.0; d <= 10; d += 4) {
          canvas.drawLine(
            r.bottomLeft + Offset(d, 0),
            r.topLeft + Offset(d + 10, 0),
            paint,
          );
        }
        canvas
          ..restore()
          ..drawRRect(
            RRect.fromRectAndRadius(r, const Radius.circular(2)),
            paint
              ..strokeWidth = 1
              ..style = PaintingStyle.stroke,
          );
      case ChartLegendMarker.circle:
        canvas.drawCircle(
          Offset(size.width / 2, y),
          4.5,
          paint..style = PaintingStyle.fill,
        );
      case ChartLegendMarker.outlinedCircle:
        canvas
          ..drawCircle(Offset(size.width / 2, y), 4.5, Paint()..color = fill)
          ..drawCircle(
            Offset(size.width / 2, y),
            4.5,
            paint
              ..strokeWidth = 1.5
              ..style = PaintingStyle.stroke,
          );
    }
  }

  @override
  bool shouldRepaint(_MarkerPainter old) =>
      old.marker != marker || old.color != color || old.fill != fill;
}
