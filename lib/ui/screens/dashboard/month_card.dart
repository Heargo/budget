import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/month_summary.dart';
import '../../../domain/dashboard/period.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';

const _mutedColor = Color(0xFF66666E);
const _lineColor = Color(0xFFEFEFF2);

/// The main white card: the balance in big, then spent and the budget ring.
class MonthCard extends StatelessWidget {
  const MonthCard({
    super.key,
    required this.summary,
    required this.unit,
    required this.monthName,
    required this.balanceLabel,
  });

  final MonthSummary summary;
  final PeriodUnit unit;
  final String monthName;
  final String balanceLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    const muted = _mutedColor;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(28),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: p.ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              key: const Key('home.remaining'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _OneLine(
                  balanceLabel,
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 4),
                _OneLine(
                  summary.balance.format(locale),
                  style: const TextStyle(
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1.2,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const Divider(height: 1, color: _lineColor),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Column(
                    key: const Key('home.spent'),
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _OneLine(switch (unit) {
                        PeriodUnit.day => l10n.spentInDay,
                        PeriodUnit.week => l10n.spentInWeek,
                        PeriodUnit.month => l10n.spentInMonth(monthName),
                        PeriodUnit.year => l10n.spentInYear,
                      }, style: const TextStyle(fontSize: 12, color: muted)),
                      const SizedBox(height: 4),
                      _OneLine(
                        summary.spent.format(locale),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      _OneLine(
                        l10n.ofBudget(
                          summary.budget.format(locale, dropZeroCents: true),
                        ),
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                _Ring(percent: summary.budgetPercent, arc: p.accent),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.percent, required this.arc});

  final int percent;
  final Color arc;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 68,
      height: 68,
      child: CustomPaint(
        painter: _RingPainter(percent / 100, arc),
        child: Center(
          child: Text(
            '$percent %',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.fraction, this.arc);

  final double fraction;
  final Color arc;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 10 * size.width / 88;
    final rect = Offset.zero & size;
    final area = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(area, 0, math.pi * 2, false, paint..color = _lineColor);
    canvas.drawArc(
      area,
      -math.pi / 2,
      math.pi * 2 * fraction.clamp(0, 1),
      false,
      paint..color = arc,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.fraction != fraction || old.arc != arc;
}

/// A text kept on one line: scaled down when the card is narrow.
class _OneLine extends StatelessWidget {
  const _OneLine(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(text, style: style, maxLines: 1),
  );
}
