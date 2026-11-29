import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/month_summary.dart';
import '../../../domain/dashboard/period.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/dark_card.dart';

const _tileColor = Color(0xFF232327);
const _trackColor = Color(0xFF2C2C31);

/// The black card: spent, budget ring, forecast, rest and per-day tiles.
class MonthCard extends StatelessWidget {
  const MonthCard({
    super.key,
    required this.summary,
    required this.unit,
    required this.monthName,
  });

  final MonthSummary summary;
  final PeriodUnit unit;
  final String monthName;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final (statusLabel, statusColor) = switch (summary.forecastStatus) {
      ForecastStatus.onTrack => (l10n.statusOnTrack, p.a2),
      ForecastStatus.tight => (l10n.statusTight, p.a3),
      ForecastStatus.overrun => (l10n.statusOverrun, p.a1),
    };
    final muted = p.card.withValues(alpha: 0.6);
    return DarkCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(switch (unit) {
                      PeriodUnit.day => l10n.spentInDay,
                      PeriodUnit.week => l10n.spentInWeek,
                      PeriodUnit.month => l10n.spentInMonth(monthName),
                      PeriodUnit.year => l10n.spentInYear,
                    }, style: TextStyle(fontSize: 13, color: muted)),
                    const SizedBox(height: 4),
                    Text(
                      summary.spent.format(locale),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.ofBudget(
                        summary.budget.format(locale, dropZeroCents: true),
                      ),
                      style: TextStyle(fontSize: 13, color: muted),
                    ),
                  ],
                ),
              ),
              _Ring(percent: summary.budgetPercent, arc: p.a1),
            ],
          ),
          if (summary.hasForecast) ...[
            const SizedBox(height: 18),
            Divider(height: 1, color: p.card.withValues(alpha: 0.12)),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.forecastTitle,
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        summary.forecast.format(locale),
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (summary.isCurrent) ...[
            if (summary.hasForecast)
              const SizedBox(height: 16)
            else ...[
              const SizedBox(height: 18),
              Divider(height: 1, color: p.card.withValues(alpha: 0.12)),
              const SizedBox(height: 18),
            ],
            Row(
              children: [
                Expanded(
                  child: _Tile(
                    label: l10n.remainingTile,
                    value: summary.remaining.format(locale),
                  ),
                ),
                if (unit != PeriodUnit.day) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: unit == PeriodUnit.year
                        ? _Tile(
                            label: l10n.monthlyAverageTile,
                            value: (summary.monthlyAverage ?? summary.spent)
                                .format(locale),
                          )
                        : _Tile(
                            label: l10n.perDayTile,
                            value: summary.perDay.format(locale),
                          ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _tileColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: context.palette.card.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ],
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
      width: 88,
      height: 88,
      child: CustomPaint(
        painter: _RingPainter(percent / 100, arc),
        child: Center(
          child: Text(
            '$percent %',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
    const stroke = 9.0;
    final rect = Offset.zero & size;
    final area = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(area, 0, math.pi * 2, false, paint..color = _trackColor);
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
