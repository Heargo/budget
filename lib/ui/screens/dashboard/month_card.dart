import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/month_summary.dart';
import '../../../domain/dashboard/period.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';

const _mutedColor = Color(0xFF66666E);
const _lineColor = Color(0xFFEFEFF2);

/// The white card: spent, budget ring, forecast and the balance tile.
class MonthCard extends StatelessWidget {
  const MonthCard({
    super.key,
    required this.summary,
    required this.unit,
    required this.monthName,
    required this.balanceLabel,
    required this.balance,
    required this.balanceShown,
    required this.onToggleBalance,
  });

  final MonthSummary summary;
  final PeriodUnit unit;
  final String monthName;
  final String balanceLabel;

  /// Null while the balance loads.
  final Money? balance;
  final bool balanceShown;
  final VoidCallback onToggleBalance;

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
                      }, style: const TextStyle(fontSize: 13, color: muted)),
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
                        style: const TextStyle(fontSize: 13, color: muted),
                      ),
                    ],
                  ),
                ),
                _Ring(percent: summary.budgetPercent, arc: p.accent),
              ],
            ),
            if (summary.hasForecast) ...[
              const SizedBox(height: 18),
              const Divider(height: 1, color: _lineColor),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.forecastTitle,
                          style: const TextStyle(fontSize: 13, color: muted),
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
            const SizedBox(height: 18),
            _BalanceTile(
              label: balanceLabel,
              balance: balance,
              shown: balanceShown,
              onToggle: onToggleBalance,
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceTile extends StatelessWidget {
  const _BalanceTile({
    required this.label,
    required this.balance,
    required this.shown,
    required this.onToggle,
  });

  final String label;
  final Money? balance;
  final bool shown;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final amount = shown && balance != null
        ? balance!.format(locale)
        : '•••• €';
    return Semantics(
      key: const Key('home.balance'),
      button: true,
      label: shown ? l10n.hideBalance : l10n.showBalance,
      excludeSemantics: true,
      onTap: onToggle,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onToggle,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: p.soft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(fontSize: 12, color: _mutedColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      amount,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                shown
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 22,
                color: _mutedColor,
              ),
            ],
          ),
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
