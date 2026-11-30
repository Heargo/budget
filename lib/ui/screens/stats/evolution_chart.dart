import 'package:material_ui/material_ui.dart';

import '../../../domain/stats/cumulative_series.dart';

/// Marker drawn on the last point of a series.
enum EvolutionDot { none, filled, hollow }

/// One series of the cumulative chart: its look and its points.
class EvolutionLine {
  const EvolutionLine({
    required this.id,
    required this.color,
    required this.strokeWidth,
    required this.points,
    this.dash,
    this.opacity = 1,
    this.dot = EvolutionDot.none,
  });

  /// `thisMonth`, `projection`, `average`, `lastYear` or `budget`.
  final String id;
  final Color color;
  final double strokeWidth;
  final List<double>? dash;

  /// 1, or 0.15 when another series is put forward.
  final double opacity;
  final List<CumulativePoint> points;
  final EvolutionDot dot;

  /// Cents on [day], or null when the series has nothing that day (the
  /// projection starts after its first point, which is "this month").
  int? centsAt(int day) {
    if (id == 'projection' && day <= points.first.day) return null;
    return cumulativeAtDay(points, day)?.cents;
  }
}

const _leftReserved = 48.0;
const _topReserved = 8.0;
const _bottomReserved = 22.0;

/// The cumulative line chart: grid, ticks, area, series, and the reading of a
/// day (vertical line, one dot per series and the [tip] bubble).
class EvolutionChart extends StatelessWidget {
  const EvolutionChart({
    super.key,
    required this.lines,
    required this.days,
    required this.tickCents,
    required this.tickLabels,
    required this.dayLabels,
    required this.areaColor,
    required this.gridColor,
    required this.tickColor,
    required this.haloColor,
    required this.semanticLabel,
    required this.onSelectDay,
    this.selectedDay,
    this.tip,
    this.height = 176,
  });

  final List<EvolutionLine> lines;

  /// Days of the month.
  final int days;

  /// Values of the left axis, in cents, from 0; the last one is the top.
  final List<int> tickCents;
  final List<String> tickLabels;

  /// Labels of the x axis by day.
  final Map<int, String> dayLabels;
  final Color areaColor;
  final Color gridColor;
  final Color tickColor;

  /// Hairline around the tick labels.
  final Color haloColor;
  final int? selectedDay;

  /// The bubble of [selectedDay], placed opposite the touched day.
  final Widget? tip;
  final String semanticLabel;
  final double height;

  /// Called with a day, or null to close the reading.
  final ValueChanged<int?> onSelectDay;

  int _dayAt(double dx, double width) {
    final t = (dx - _leftReserved) / (width - _leftReserved);
    return (t * (days - 1)).round().clamp(0, days - 1) + 1;
  }

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.copyWith(
      fontSize: 10,
      color: tickColor,
      shadows: [
        for (final o in const [
          Offset(-1, 0),
          Offset(1, 0),
          Offset(0, -1),
          Offset(0, 1),
        ])
          Shadow(color: haloColor, offset: o),
      ],
    );
    return Semantics(
      container: true,
      label: semanticLabel,
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth;
            final day = selectedDay;
            final dayX = day == null
                ? 0.0
                : _leftReserved +
                      (day - 1) / (days - 1) * (width - _leftReserved);
            return TapRegion(
              onTapOutside: (_) {
                if (selectedDay != null) onSelectDay(null);
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (d) {
                        final tapped = _dayAt(d.localPosition.dx, width);
                        onSelectDay(tapped == selectedDay ? null : tapped);
                      },
                      onHorizontalDragStart: (d) =>
                          onSelectDay(_dayAt(d.localPosition.dx, width)),
                      onHorizontalDragUpdate: (d) =>
                          onSelectDay(_dayAt(d.localPosition.dx, width)),
                      child: CustomPaint(
                        painter: _EvolutionPainter(
                          lines: lines,
                          days: days,
                          tickCents: tickCents,
                          tickLabels: tickLabels,
                          dayLabels: dayLabels,
                          areaColor: areaColor,
                          gridColor: gridColor,
                          selectedDay: day,
                          style: style,
                          textDirection: Directionality.of(context),
                          haloColor: haloColor,
                          lineColor: tickColor,
                        ),
                      ),
                    ),
                  ),
                  if (tip != null && day != null)
                    Positioned(
                      top: 0,
                      left: dayX > width / 2 ? _leftReserved + 8 : null,
                      right: dayX > width / 2 ? null : 8,
                      child: IgnorePointer(child: tip),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EvolutionPainter extends CustomPainter {
  _EvolutionPainter({
    required this.lines,
    required this.days,
    required this.tickCents,
    required this.tickLabels,
    required this.dayLabels,
    required this.areaColor,
    required this.gridColor,
    required this.selectedDay,
    required this.style,
    required this.textDirection,
    required this.haloColor,
    required this.lineColor,
  });

  final List<EvolutionLine> lines;
  final int days;
  final List<int> tickCents;
  final List<String> tickLabels;
  final Map<int, String> dayLabels;
  final Color areaColor;
  final Color gridColor;
  final int? selectedDay;
  final TextStyle style;
  final TextDirection textDirection;
  final Color haloColor;
  final Color lineColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = _leftReserved;
    const top = _topReserved;
    final bottom = size.height - _bottomReserved;
    final maxCents = tickCents.last <= 0 ? 1 : tickCents.last;
    double x(int day) => left + (day - 1) / (days - 1) * (size.width - left);
    double y(num cents) => bottom - cents / maxCents * (bottom - top);

    final grid = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var i = 0; i < tickCents.length; i++) {
      final ty = y(tickCents[i]);
      canvas.drawLine(Offset(left, ty), Offset(size.width, ty), grid);
      _text(canvas, tickLabels[i], Offset(left - 6, ty), alignRight: true);
    }
    for (final e in dayLabels.entries) {
      _text(
        canvas,
        e.value,
        Offset(x(e.key), bottom + 4),
        centerX: true,
        belowOnly: true,
        maxRight: size.width,
      );
    }

    Path pathOf(EvolutionLine l) {
      final path = Path();
      for (var i = 0; i < l.points.length; i++) {
        final pt = l.points[i];
        final o = Offset(x(pt.day), y(pt.amount.cents));
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      return path;
    }

    for (final l in lines) {
      if (l.id != 'thisMonth' || l.points.isEmpty) continue;
      final area = pathOf(l)
        ..lineTo(x(l.points.last.day), bottom)
        ..lineTo(x(l.points.first.day), bottom)
        ..close();
      canvas.drawPath(
        area,
        Paint()..color = areaColor.withValues(alpha: areaColor.a * l.opacity),
      );
    }

    for (final l in lines.reversed) {
      if (l.points.isEmpty) continue;
      final color = l.color.withValues(alpha: l.color.a * l.opacity);
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = l.strokeWidth
        ..strokeCap = (l.dash?.first ?? 2) <= 1
            ? StrokeCap.round
            : StrokeCap.butt
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(_dashed(pathOf(l), l.dash), paint);
      final last = l.points.last;
      final c = Offset(x(last.day), y(last.amount.cents));
      switch (l.dot) {
        case EvolutionDot.none:
          break;
        case EvolutionDot.filled:
          canvas
            ..drawCircle(c, 5, Paint()..color = haloColor)
            ..drawCircle(c, 4, Paint()..color = color);
        case EvolutionDot.hollow:
          canvas
            ..drawCircle(c, 4, Paint()..color = haloColor)
            ..drawCircle(c, 4, paint..strokeWidth = 1.5);
      }
    }

    final day = selectedDay;
    if (day != null) {
      canvas.drawLine(
        Offset(x(day), top),
        Offset(x(day), bottom),
        Paint()
          ..color = lineColor
          ..strokeWidth = 1,
      );
      for (final l in lines) {
        final cents = l.centsAt(day);
        if (cents == null || l.id == 'budget') continue;
        final c = Offset(x(day), y(cents));
        canvas
          ..drawCircle(c, 5, Paint()..color = haloColor)
          ..drawCircle(
            c,
            3.5,
            Paint()..color = l.color.withValues(alpha: l.color.a * l.opacity),
          );
      }
    }
  }

  Path _dashed(Path path, List<double>? dash) {
    if (dash == null) return path;
    final out = Path();
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      var i = 0;
      while (d < m.length) {
        final on = dash[i % dash.length];
        out.addPath(m.extractPath(d, d + on), Offset.zero);
        d += on + dash[(i + 1) % dash.length];
        i += 2;
      }
    }
    return out;
  }

  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    bool alignRight = false,
    bool centerX = false,
    bool belowOnly = false,
    double? maxRight,
  }) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: textDirection,
    )..layout();
    var dx = alignRight
        ? at.dx - tp.width
        : centerX
        ? at.dx - tp.width / 2
        : at.dx;
    if (maxRight != null && dx + tp.width > maxRight) dx = maxRight - tp.width;
    if (dx < 0) dx = 0;
    final dy = belowOnly ? at.dy : at.dy - tp.height / 2;
    tp.paint(canvas, Offset(dx, dy));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_EvolutionPainter old) => true;
}
