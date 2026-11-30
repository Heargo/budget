import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/dashboard/account_filter.dart';
import '../../../application/stats.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/chart_card.dart';
import '../../widgets/chart_legend.dart';

/// Spending of the last 6 months, with the budget line and the forecast part.
class TrendTab extends ConsumerWidget {
  const TrendTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final filter = ref.watch(accountFilterProvider);
    final trend = ref.watch(trendProvider(filter)).value;
    if (trend == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartCard(
          color: p.a3,
          title: l10n.statsTrendTitle,
          subtitle: l10n.statsTrendRange(
            DateFormat.MMM(locale).format(trend.months.first.month),
            DateFormat.yMMM(locale).format(trend.months.last.month),
          ),
          child: trend.hasHistory
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),
                    _Bars(trend: trend),
                    const SizedBox(height: 12),
                    _Legend(trend: trend),
                  ],
                )
              : Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    l10n.statsTrendNoHistory,
                    key: const Key('stats.trend.noHistory'),
                    style: TextStyle(fontSize: 13, color: p.textSecondary),
                  ),
                ),
        ),
        const SizedBox(height: 18),
        Container(
          key: const Key('stats.trend.explain'),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.statsTrendForecastTitle,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.statsTrendForecastBody,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: p.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.trend});

  final Trend trend;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final current = trend.months.last;
    return ChartLegend(
      items: [
        ChartLegendItem(
          marker: ChartLegendMarker.square,
          label: l10n.statsTrendActual,
          color: p.ink.withValues(alpha: 0.35),
        ),
        if (current.projected.cents > 0)
          ChartLegendItem(
            marker: ChartLegendMarker.hatchedSquare,
            label: l10n.statsTrendForecastUntil(
              DateFormat.MMM(locale).format(current.month),
            ),
            value: '+${current.projected.formatRounded(locale)}',
            color: p.ink,
          ),
        if (trend.budget.cents > 0)
          ChartLegendItem(
            marker: ChartLegendMarker.dashed,
            label: l10n.statsTrendBudget,
            value: trend.budget.format(locale, dropZeroCents: true),
            color: p.ink,
          ),
      ],
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({required this.trend});

  final Trend trend;

  static const _maxHeight = 130.0;
  static const _labelHeight = 20.0;
  static const _labelGap = 6.0;
  static const _valueHeight = 18.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    var top = trend.budget.cents;
    for (final m in trend.months) {
      final total = m.actual.cents + m.projected.cents;
      if (total > top) top = total;
    }
    final max = top == 0 ? 1.0 : top * 1.1;
    double h(int cents) => _maxHeight * cents / max;
    String key(DateTime m) => '${m.year}-${m.month.toString().padLeft(2, '0')}';

    return SizedBox(
      height: _maxHeight + _labelGap + _labelHeight + _valueHeight,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          if (trend.budget.cents > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom:
                  _valueHeight +
                  _labelHeight +
                  _labelGap +
                  h(trend.budget.cents),
              child: CustomPaint(
                key: const Key('stats.trend.budgetLine'),
                size: const Size.fromHeight(1.5),
                painter: _DashedLine(p.ink),
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final m in trend.months)
                Expanded(
                  child: Column(
                    key: Key('stats.trend.bar.${key(m.month)}'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (m.projected.cents > 0)
                        Container(
                          height: h(m.projected.cents),
                          margin: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: const BoxDecoration(
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(6),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _Hatch(p.ink),
                          ),
                        ),
                      Container(
                        height: h(m.actual.cents),
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: m == trend.months.last
                              ? p.ink
                              : p.ink.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.vertical(
                            top: m.projected.cents > 0
                                ? Radius.zero
                                : const Radius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: _labelGap),
                      SizedBox(
                        key: Key('stats.trend.label.${key(m.month)}'),
                        height: _labelHeight,
                        child: Text(
                          toBeginningOfSentenceCase(
                            DateFormat.MMM(locale).format(m.month),
                            locale,
                          ),
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                      SizedBox(
                        height: _valueHeight,
                        child: Text(
                          m.actual.cents == 0 && m.projected.cents == 0
                              ? l10n.statsTrendNoValue
                              : m.actual.formatRounded(locale),
                          key: Key('stats.trend.bar.${key(m.month)}.value'),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Dashed horizontal line.
class _DashedLine extends CustomPainter {
  const _DashedLine(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, 0), Offset(x + 5, 0), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) => old.color != color;
}

/// 45 degree hatching over the forecast part of a bar: 2 px of ink, 4 px of
/// white at 70 %.
class _Hatch extends CustomPainter {
  const _Hatch(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.7),
    );
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2 * 1.4142;
    const step = 6 * 1.4142;
    for (var x = -size.height; x < size.width; x += step) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Hatch old) => old.color != color;
}
