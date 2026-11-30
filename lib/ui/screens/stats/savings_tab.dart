import 'dart:math' as math;
import 'dart:ui' as ui show FontFeature, TextDirection;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/navigation.dart';
import '../../../application/savings.dart';
import '../../../domain/money.dart';
import '../../../domain/stats/savings.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/chart_card.dart';
import '../../widgets/chart_legend.dart';

/// Savings per month or per year: bars around a zero line, the detail of the
/// selected period, three tiles and how it is calculated.
class SavingsTab extends ConsumerWidget {
  const SavingsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(savingsDataProvider);
    final view = ref.watch(savingsViewProvider);
    final mode = ref.watch(savingsModeProvider);
    if (data == null) return const SizedBox.shrink();
    if (mode == SavingsMode.savings && !data.hasSavingsAccount) {
      return const _EmptyCard();
    }
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final all = mode == SavingsMode.all;
    final byMonth = view.unit == SavingsUnit.month;
    final periods = data.periods;
    final selected = (view.selected ?? periods.length - 1).clamp(
      0,
      periods.length - 1,
    );
    final range = byMonth
        ? l10n.statsTrendRange(
            DateFormat.yMMM(locale).format(periods.first.start),
            DateFormat.yMMM(locale).format(periods.last.start),
          )
        : l10n.statsTrendRange(
            '${periods.first.start.year}',
            '${periods.last.start.year}',
          );
    final totals = data.totals;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChartCard(
          title: all
              ? l10n.statsSavingsTitleAll
              : l10n.statsSavingsTitleSavings,
          subtitle: range,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              Row(
                children: [
                  Flexible(
                    child: _UnitButton(
                      key: const Key('stats.savings.unit.month'),
                      label: l10n.statsSavingsUnitMonth,
                      selected: byMonth,
                      onTap: () => ref
                          .read(savingsViewProvider.notifier)
                          .setUnit(SavingsUnit.month),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: _UnitButton(
                      key: const Key('stats.savings.unit.year'),
                      label: l10n.statsSavingsUnitYear,
                      selected: !byMonth,
                      onTap: () => ref
                          .read(savingsViewProvider.notifier)
                          .setUnit(SavingsUnit.year),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _Bars(
                periods: periods,
                selected: selected,
                byMonth: byMonth,
                onSelect: (i) =>
                    ref.read(savingsViewProvider.notifier).select(i),
              ),
              const SizedBox(height: 12),
              _Detail(
                period: periods[selected],
                all: all,
                byMonth: byMonth,
                today: data.today,
              ),
              const SizedBox(height: 12),
              ChartLegend(
                items: [
                  ChartLegendItem(
                    marker: ChartLegendMarker.square,
                    label: l10n.statsSavingsLegendSetAside,
                    color: p.positive,
                  ),
                  ChartLegendItem(
                    marker: ChartLegendMarker.square,
                    label: all
                        ? l10n.statsSavingsLegendOverspent
                        : l10n.statsSavingsLegendWithdrawn,
                    color: p.negative,
                  ),
                  ChartLegendItem(
                    marker: ChartLegendMarker.hatchedSquare,
                    label: l10n.statsSavingsLegendCurrent,
                    color: p.positive,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                all
                    ? l10n.statsSavingsSubAll
                    : l10n.statsSavingsSubSavings(data.savingsNames.join(', ')),
                key: const Key('stats.savings.sub'),
                style: TextStyle(fontSize: 10, color: p.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final values = [
              signedEuros(totals.total, locale),
              signedEuros(totals.average, locale),
              totals.rate == null ? l10n.statsTrendNoValue : '${totals.rate} %',
            ];
            final scale = _commonScale(
              context,
              values,
              (constraints.maxWidth - 16) / 3 - 24,
            );
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _Tile(
                      tileKey: const Key('stats.savings.tile.total'),
                      label: byMonth
                          ? l10n.statsSavingsTotalMonths
                          : l10n.statsSavingsTotalSince(
                              '${periods.first.start.year}',
                            ),
                      value: values[0],
                      valueScale: scale,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Tile(
                      tileKey: const Key('stats.savings.tile.average'),
                      label: byMonth
                          ? l10n.statsSavingsAverageMonth
                          : l10n.statsSavingsAverageYear,
                      value: values[1],
                      valueScale: scale,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Tile(
                      tileKey: const Key('stats.savings.tile.rate'),
                      label: all
                          ? l10n.statsSavingsRateAll
                          : l10n.statsSavingsRateSavings,
                      value: values[2],
                      valueScale: scale,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),
        Container(
          key: const Key('stats.savings.explain'),
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: p.card,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.statsSavingsExplainTitle,
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
              const SizedBox(height: 6),
              Text(
                all
                    ? l10n.statsSavingsExplainAll
                    : l10n.statsSavingsExplainSavings,
                style: TextStyle(fontSize: 13, height: 1.5, color: p.ink),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// [money] rounded to the euro with its sign; zero has none.
String signedEuros(Money money, String locale) {
  final euros = (money.cents.abs() + 50) ~/ 100;
  if (euros == 0) return const Money(0).format(locale, dropZeroCents: true);
  return Money(money.cents < 0 ? -euros * 100 : euros * 100)
      .format(locale, signed: true, dropZeroCents: true);
}

class _UnitButton extends StatelessWidget {
  const _UnitButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            widthFactor: 1,
            child: Container(
              height: 32,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? p.ink : p.card,
                border: Border.all(color: selected ? p.ink : p.outline),
                borderRadius: BorderRadius.circular(16),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: selected ? p.card : p.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One scale for the three amounts: 1, or the one that fits the widest.
double _commonScale(BuildContext context, List<String> values, double inner) {
  final user = MediaQuery.textScalerOf(context);
  var scale = 1.0;
  for (final v in values) {
    final painter = TextPainter(
      text: TextSpan(
        text: v,
        style: DefaultTextStyle.of(context).style.merge(_valueStyle),
      ),
      textDirection: ui.TextDirection.ltr,
      textScaler: user,
    )..layout();
    if (painter.width > inner) scale = math.min(scale, inner / painter.width);
    painter.dispose();
  }
  return scale;
}

const _valueStyle = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w600,
  letterSpacing: -0.3,
  fontFeatures: [ui.FontFeature.tabularFigures()],
);

class _Tile extends StatelessWidget {
  const _Tile({
    required this.tileKey,
    required this.label,
    required this.value,
    required this.valueScale,
  });

  final Key tileKey;
  final String label;
  final String value;

  /// Common scale of the three amounts, so they all share one font size.
  final double valueScale;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      key: tileKey,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            height: 26,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                height: 13 / 10,
                color: p.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            softWrap: false,
            textScaler: TextScaler.linear(
              MediaQuery.textScalerOf(context).scale(1) * valueScale,
            ),
            style: _valueStyle.copyWith(color: p.ink),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({
    required this.period,
    required this.all,
    required this.byMonth,
    required this.today,
  });

  final SavingsPeriod period;
  final bool all;
  final bool byMonth;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final name = byMonth
        ? toBeginningOfSentenceCase(
            DateFormat.yMMMM(locale).format(period.start),
            locale,
          )
        : '${period.start.year}';
    final head = !period.isCurrent
        ? name
        : byMonth
        ? l10n.statsSavingsDetailMonthNow(name)
        : l10n.statsSavingsDetailYearNow(
            name,
            DateFormat.MMM(locale).format(today),
          );
    final rows = all
        ? [
            (l10n.statsSavingsIncome, signedEuros(period.income, locale)),
            (l10n.statsSavingsExpenses, signedEuros(-period.expenses, locale)),
            (l10n.statsSavingsSaved, signedEuros(period.value, locale)),
          ]
        : [
            (l10n.statsSavingsDeposits, signedEuros(period.deposits, locale)),
            (
              l10n.statsSavingsWithdrawals,
              signedEuros(-period.withdrawals, locale),
            ),
            (l10n.statsSavingsInterest, signedEuros(period.interest, locale)),
            (l10n.statsSavingsVariation, signedEuros(period.value, locale)),
          ];
    return Container(
      key: const Key('stats.savings.detail'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            head,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          for (final (label, value) in rows) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.ink,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars({
    required this.periods,
    required this.selected,
    required this.byMonth,
    required this.onSelect,
  });

  final List<SavingsPeriod> periods;
  final int selected;
  final bool byMonth;
  final ValueChanged<int> onSelect;

  static const _height = 170.0;
  static const _pad = 18.0;
  static const _valueHeight = 14.0;
  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;

    var maxPos = 0;
    var maxNeg = 0;
    for (final period in periods) {
      final v = period.value.cents;
      if (v > maxPos) maxPos = v;
      if (-v > maxNeg) maxNeg = -v;
    }
    const usable = _height - 2 * _pad;
    final range = maxPos + maxNeg;
    final zeroY = range == 0 ? _height / 2 : _pad + usable * maxPos / range;
    double heightOf(int cents) {
      if (cents == 0 || range == 0) return 0;
      final h = usable * cents.abs() / range;
      return h < 2 ? 2 : h;
    }

    String periodName(SavingsPeriod period) => byMonth
        ? DateFormat.yMMMM(locale).format(period.start)
        : '${period.start.year}';

    return Column(
      children: [
        SizedBox(
          height: _height,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: zeroY,
                child: Container(
                  height: 1,
                  color: p.ink.withValues(alpha: 0.5),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < periods.length; i++) ...[
                    if (i > 0) const SizedBox(width: _gap),
                    Expanded(
                      child: _BarSlot(
                        key: Key('stats.savings.bar.$i'),
                        period: periods[i],
                        label: l10n.statsSavingsBar(
                          periodName(periods[i]),
                          signedEuros(periods[i].value, locale),
                        ),
                        valueText: signedEuros(periods[i].value, locale),
                        showValue: !byMonth || i == selected,
                        selected: i == selected,
                        zeroY: zeroY,
                        barHeight: heightOf(periods[i].value.cents),
                        onTap: () => onSelect(i),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < periods.length; i++) ...[
              if (i > 0) const SizedBox(width: _gap),
              Expanded(
                child: Text(
                  byMonth
                      ? DateFormat.MMMM(locale)
                            .format(periods[i].start)
                            .substring(0, 1)
                            .toUpperCase()
                      : '${periods[i].start.year}',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: TextStyle(fontSize: 10, color: p.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _BarSlot extends StatelessWidget {
  const _BarSlot({
    super.key,
    required this.period,
    required this.label,
    required this.valueText,
    required this.showValue,
    required this.selected,
    required this.zeroY,
    required this.barHeight,
    required this.onTap,
  });

  final SavingsPeriod period;
  final String label;
  final String valueText;
  final bool showValue;
  final bool selected;
  final double zeroY;
  final double barHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cents = period.value.cents;
    final negative = cents < 0;
    final color = negative ? p.negative : p.positive;
    final barTop = negative ? zeroY : zeroY - barHeight;
    final valueTop = negative
        ? zeroY + barHeight + 2
        : zeroY - barHeight - _Bars._valueHeight - 2;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, box) {
            final width = box.maxWidth * 0.7 < 30 ? box.maxWidth * 0.7 : 30.0;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (barHeight > 0)
                  Positioned(
                    left: (box.maxWidth - width) / 2,
                    width: width,
                    top: barTop,
                    height: barHeight,
                    child: Opacity(
                      opacity: selected ? 1 : 0.55,
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: period.isCurrent ? null : color,
                          border: selected
                              ? Border.all(color: p.ink, width: 2)
                              : null,
                          borderRadius: negative
                              ? const BorderRadius.vertical(
                                  bottom: Radius.circular(6),
                                )
                              : const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                        ),
                        child: period.isCurrent
                            ? CustomPaint(
                                size: Size.infinite,
                                painter: _Hatch(color),
                              )
                            : null,
                      ),
                    ),
                  ),
                if (showValue)
                  Positioned(
                    left: -24,
                    right: -24,
                    top: cents == 0 ? zeroY - _Bars._valueHeight - 2 : valueTop,
                    height: _Bars._valueHeight,
                    child: Center(
                      child: Text(
                        valueText,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                          fontFeatures: const [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 45 degree hatching of the current period: 3 px of colour, 3 px of white
/// at 75 %.
class _Hatch extends CustomPainter {
  const _Hatch(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.75),
    );
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3 * 1.4142;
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

class _EmptyCard extends ConsumerWidget {
  const _EmptyCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return Container(
      key: const Key('stats.savings.empty'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.statsSavingsEmptyTitle,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            l10n.statsSavingsEmptyBody,
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: p.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Material(
            color: p.ink,
            shape: const StadiumBorder(),
            child: InkWell(
              key: const Key('stats.savings.openAccounts'),
              customBorder: const StadiumBorder(),
              onTap: () =>
                  ref.read(mainTabProvider.notifier).select(MainTab.accounts),
              child: Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                alignment: Alignment.center,
                child: Text(
                  l10n.statsSavingsOpenAccounts,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.card,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
