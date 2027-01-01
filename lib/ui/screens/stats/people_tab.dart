import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/people_stats.dart';
import '../../../application/providers.dart';
import '../../../domain/model/person.dart';
import '../../../domain/model/transaction.dart';
import '../../../domain/money.dart';
import '../../../domain/stats/nice_ticks.dart';
import '../../../domain/stats/people_spending.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/category_icons.dart';
import '../../widgets/dashed_border_painter.dart';
import '../../widgets/done_by.dart';

/// One of the three shares, as every card draws it.
class _Who {
  const _Who(this.id, this.personId, this.name, this.color, this.amount);

  /// `me`, `other` or `unset`.
  final String id;

  /// Null for the expenses to be set.
  final String? personId;
  final String name;

  /// Null for the expenses to be set, drawn hatched.
  final Color? color;
  final Money Function(PeopleShares) amount;
}

/// « Moi » first, then the other person, then what is to be set.
List<_Who> _whos(BuildContext context, PeopleStats stats) {
  final p = context.palette;
  final l10n = AppLocalizations.of(context);
  Person person({required bool me}) =>
      stats.people.people.firstWhere((x) => (x.id == stats.people.me) == me);
  final me = person(me: true);
  final other = person(me: false);
  return [
    _Who(
      'me',
      me.id,
      shownPersonName(l10n, me.name, isMe: true),
      p.ink,
      (s) => s.me,
    ),
    _Who(
      'other',
      other.id,
      shownPersonName(l10n, other.name, isMe: false),
      p.accent,
      (s) => s.other,
    ),
    _Who('unset', null, l10n.statsPeopleUnset, null, (s) => s.unset),
  ];
}

String _monthName(DateTime month, String locale, {bool year = false}) =>
    toBeginningOfSentenceCase(
      (year ? DateFormat.yMMMM(locale) : DateFormat.MMMM(locale)).format(month),
      locale,
    );

String _monthKey(DateTime m) =>
    '${m.year}-${m.month.toString().padLeft(2, '0')}';

typedef _OnAssign = void Function(Transaction t, _Who who, String label);

/// Saves who made [t] and offers to undo it.
Future<void> _assign(
  BuildContext context,
  WidgetRef ref,
  Transaction t,
  _Who who,
  String label,
) async {
  final l10n = AppLocalizations.of(context);
  final repository = ref.read(transactionRepositoryProvider);
  final accounts = ref.read(accountRepositoryProvider);
  Future<void> set(String? personId) => setDoneBy(
    repository: repository,
    accounts: accounts,
    transactionId: t.id,
    personId: personId,
  );
  await set(who.personId);
  if (!context.mounted) return;
  showAppToast(
    context,
    l10n.statsPeopleAssigned(label, who.name),
    actionLabel: l10n.statsPeopleUndo,
    onAction: () => set(t.personId),
  );
}

/// The expenses of one joint account by person.
class PeopleTab extends ConsumerWidget {
  const PeopleTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final stats = ref.watch(peopleStatsProvider);
    if (stats == null) return const SizedBox.shrink();
    final whos = _whos(context, stats);
    final shown = stats.shown;
    final monthName = _monthName(shown.month, locale, year: true);
    final month = shown.month == stats.months.last.month
        ? l10n.statsPeopleCurrentMonth(monthName)
        : monthName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SharesCard(
          stats: stats,
          whos: whos,
          month: month,
          onAssign: (t, who, label) => _assign(context, ref, t, who, label),
        ),
        const SizedBox(height: 14),
        _MonthsCard(stats: stats, whos: whos),
        const SizedBox(height: 14),
        _CategoriesCard(stats: stats, whos: whos, month: month),
        const SizedBox(height: 14),
        Text(
          l10n.statsPeopleNote,
          style: TextStyle(fontSize: 11, height: 1.45, color: p.textMuted),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    required this.title,
    required this.side,
    required this.children,
  });

  final String title;
  final String side;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(26),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: p.ink),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(side, style: TextStyle(fontSize: 11, color: p.textMuted)),
              ],
            ),
            const SizedBox(height: 14),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SharesCard extends StatelessWidget {
  const _SharesCard({
    required this.stats,
    required this.whos,
    required this.month,
    required this.onAssign,
  });

  final PeopleStats stats;
  final List<_Who> whos;
  final String month;
  final _OnAssign onAssign;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final shown = stats.shown;
    return _Card(
      title: l10n.statsPeopleTitle,
      side: month,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 8,
          children: [
            KeyedSubtree(
              key: const Key('stats.people.total'),
              child: Text(
                shown.total.format(locale),
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.8,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(
                l10n.statsPeopleSpentTogether,
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
            ),
          ],
        ),
        for (final who in whos)
          if (who.color != null || shown.unset.cents > 0) ...[
            const SizedBox(height: 14),
            _ShareRow(who: who, shares: shown),
          ],
        if (stats.detail.unset.isNotEmpty) ...[
          const SizedBox(height: 14),
          // A new list folds again for another month or account.
          _ToSet(
            key: ValueKey((stats.account.id, shown.month)),
            stats: stats,
            whos: whos,
            onAssign: onAssign,
          ),
        ],
      ],
    );
  }
}

class _ShareRow extends StatelessWidget {
  _ShareRow({required this.who, required this.shares})
    : super(key: Key('stats.people.row.${who.id}'));

  final _Who who;
  final PeopleShares shares;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final locale = Localizations.localeOf(context).languageCode;
    final amount = who.amount(shares);
    final largest = shares.largest.cents;
    return Row(
      children: [
        ExcludeSemantics(child: _Dot(who: who, size: 32)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      who.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${shares.percentOf(amount)} %',
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 70),
                    child: Text(
                      amount.format(locale),
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                height: 10,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: p.line,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: FractionallySizedBox(
                  widthFactor: largest == 0 ? 0 : amount.cents / largest,
                  heightFactor: 1,
                  child: _Fill(
                    color: who.color,
                    radius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A person's initial, or a dashed « ? » for what is to be set.
class _Dot extends StatelessWidget {
  const _Dot({required this.who, required this.size});

  final _Who who;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = who.color;
    if (color != null) {
      return PersonDot(name: who.name, color: color, size: size);
    }
    return CustomPaint(
      painter: DashedBorderPainter(color: p.iconMuted, radius: size / 2),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Text(
            '?',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: p.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

/// A piece of bar: the person's colour, or grey hatching.
class _Fill extends StatelessWidget {
  const _Fill({required this.color, required this.radius});

  final Color? color;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ClipRRect(
      borderRadius: radius,
      child: color != null
          ? ColoredBox(color: color!, child: const SizedBox.expand())
          : CustomPaint(
              painter: _GreyHatch(p.handle, p.iconMuted),
              child: const SizedBox.expand(),
            ),
    );
  }
}

class _GreyHatch extends CustomPainter {
  const _GreyHatch(this.background, this.stripe);

  final Color background;
  final Color stripe;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawRect(Offset.zero & size, Paint()..color = background);
    final paint = Paint()
      ..color = stripe
      ..strokeWidth = 2;
    for (var x = -size.height; x < size.width; x += 6) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_GreyHatch old) =>
      old.background != background || old.stripe != stripe;
}

/// The expenses to be set, each with one button per person.
class _ToSet extends StatefulWidget {
  const _ToSet({
    super.key,
    required this.stats,
    required this.whos,
    required this.onAssign,
  });

  final PeopleStats stats;
  final List<_Who> whos;
  final _OnAssign onAssign;

  @override
  State<_ToSet> createState() => _ToSetState();
}

class _ToSetState extends State<_ToSet> {
  static const _folded = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final unset = widget.stats.detail.unset;
    final hidden = _all ? 0 : unset.length - _folded;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.statsPeopleAsk(unset.length),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          for (final t in _all ? unset : unset.take(_folded)) ...[
            const SizedBox(height: 8),
            _expense(context, t, locale),
          ],
          if (hidden > 0)
            TextButton(
              key: const Key('stats.people.more'),
              style: TextButton.styleFrom(
                foregroundColor: p.ink,
                minimumSize: const Size(48, 48),
              ),
              onPressed: () => setState(() => _all = true),
              child: Text(l10n.statsPeopleMore(hidden)),
            ),
        ],
      ),
    );
  }

  Widget _expense(BuildContext context, Transaction t, String locale) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final label = t.label.isNotEmpty
        ? t.label
        : widget.stats.categories[t.categoryId]?.name ??
              l10n.statsPeopleNoCategory;
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        ),
        Text(
          '${DateFormat.MMMd(locale).format(t.date)} · '
          '${(-t.amount).format(locale)}',
          style: TextStyle(fontSize: 11, color: p.textMuted),
        ),
      ],
    );
    final buttons = [
      for (final who in widget.whos.take(2))
        _AssignButton(
          key: Key('stats.people.assign.${t.id}.${who.id}'),
          who: who,
          semantics: l10n.statsPeopleAssignSemantics(label, who.name),
          onTap: () => widget.onAssign(t, who, label),
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        // Too narrow for one line: the buttons go under the expense.
        if (constraints.maxWidth <
            MediaQuery.textScalerOf(context).scale(240)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              const SizedBox(height: 6),
              Wrap(spacing: 8, runSpacing: 8, children: buttons),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: text),
            for (final b in buttons) ...[const SizedBox(width: 8), b],
          ],
        );
      },
    );
  }
}

class _AssignButton extends StatelessWidget {
  const _AssignButton({
    super.key,
    required this.who,
    required this.semantics,
    required this.onTap,
  });

  final _Who who;
  final String semantics;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Semantics(
      container: true,
      button: true,
      label: semantics,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: p.card,
        shape: StadiumBorder(side: BorderSide(color: p.outline)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            constraints: BoxConstraints(
              minHeight: 48,
              maxWidth: MediaQuery.textScalerOf(context).scale(92),
            ),
            padding: const EdgeInsets.only(left: 8, right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Dot(who: who, size: 20),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    who.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The 6 months side by side; touching one chooses it for the whole tab.
class _MonthsCard extends ConsumerWidget {
  const _MonthsCard({required this.stats, required this.whos});

  final PeopleStats stats;
  final List<_Who> whos;

  static const _barsHeight = 150.0;
  static const _labelHeight = 20.0;
  static const _axisWidth = 34.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final months = stats.months;
    final largest = months
        .map((m) => m.largest.cents)
        .reduce((a, b) => a > b ? a : b);
    final ticks = niceTicks(Money(largest), 3);
    final headroom = (largest * 1.1).round();
    final top = largest == 0
        ? 1
        : (ticks.last.cents > headroom ? ticks.last.cents : headroom);
    final labelHeight = MediaQuery.textScalerOf(context).scale(_labelHeight);

    return _Card(
      title: l10n.statsPeopleByMonth,
      side: l10n.statsTrendRange(
        DateFormat.MMM(locale).format(months.first.month),
        DateFormat.yMMM(locale).format(months.last.month),
      ),
      children: [
        SizedBox(
          // Room above the bars for the label of the highest tick.
          height: _barsHeight + labelHeight + 28,
          child: Stack(
            children: [
              if (largest > 0)
                for (final tick in ticks.skip(1))
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: labelHeight + 12 + _barsHeight * tick.cents / top,
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tick.formatRounded(locale),
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                              fontSize: 10,
                              color: p.textSecondary,
                            ),
                          ),
                          Container(height: 1, color: p.line),
                        ],
                      ),
                    ),
                  ),
              Positioned.fill(
                left: _axisWidth,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final m in months) ...[
                      if (m != months.first) const SizedBox(width: 2),
                      Expanded(
                        child: _month(context, ref, m, top, labelHeight),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Divider(height: 1, thickness: 1, color: p.line),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            for (final who in whos)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 10,
                    height: 12,
                    child: _Fill(
                      color: who.color,
                      radius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(who.name, style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          l10n.statsPeopleMonthHint(_monthName(months.last.month, locale)),
          style: TextStyle(fontSize: 10, color: p.textSecondary),
        ),
      ],
    );
  }

  Widget _month(
    BuildContext context,
    WidgetRef ref,
    PeopleMonth m,
    int top,
    double labelHeight,
  ) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final selected = m.month == stats.shown.month;
    final label = l10n.statsPeopleMonthSemantics(
      _monthName(m.month, locale),
      [
        for (final who in whos)
          if (who.color != null || m.unset.cents > 0)
            '${who.name} ${who.amount(m).formatRounded(locale)}',
      ].join(', '),
    );
    void select() =>
        ref.read(peopleMonthChoiceProvider.notifier).select(m.month);
    return Semantics(
      key: Key('stats.people.month.${_monthKey(m.month)}'),
      container: true,
      button: true,
      selected: selected,
      label: label,
      onTap: select,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: Material(
          color: selected ? p.bg : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: select,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (final who in whos)
                        if (who.amount(m).cents > 0)
                          Flexible(
                            child: Container(
                              height: _barsHeight * who.amount(m).cents / top,
                              constraints: const BoxConstraints(maxWidth: 10),
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              child: _Fill(
                                color: who.color,
                                radius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: labelHeight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        DateFormat.MMM(locale).format(m.month),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: selected ? p.ink : p.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoriesCard extends StatelessWidget {
  const _CategoriesCard({
    required this.stats,
    required this.whos,
    required this.month,
  });

  final PeopleStats stats;
  final List<_Who> whos;
  final String month;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final rows = stats.detail.categories;
    return _Card(
      title: l10n.statsPeopleByCategory,
      side: month,
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Divider(height: 24, thickness: 1, color: p.line),
          _category(context, rows[i], rows.first.total.cents),
        ],
      ],
    );
  }

  Widget _category(BuildContext context, PeopleCategory c, int max) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final category = stats.categories[c.categoryId];
    final parts = [
      for (final who in whos)
        if (who.amount(c).cents > 0) who,
    ];
    final share = c.total.cents / max;
    return Column(
      key: Key('stats.people.category.${c.categoryId}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: category == null ? p.line : p.resolve(category.colorRef),
                shape: BoxShape.circle,
              ),
              child: Icon(
                category == null
                    ? Icons.more_horiz_rounded
                    : categoryIcon(category.iconId),
                size: 15,
                color: p.ink,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                category?.name ?? l10n.statsPeopleNoCategory,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              c.total.format(locale),
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: share < 0.06 ? 0.06 : share,
            child: SizedBox(
              height: 10,
              child: Row(
                children: [
                  for (var i = 0; i < parts.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2),
                    Expanded(
                      flex: parts[i].amount(c).cents,
                      child: _Fill(
                        color: parts[i].color,
                        radius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 14,
          runSpacing: 4,
          children: [
            for (final who in parts)
              Text.rich(
                TextSpan(
                  text: '${who.name} ',
                  children: [
                    TextSpan(
                      text: who.amount(c).format(locale),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                  ],
                ),
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
          ],
        ),
      ],
    );
  }
}
