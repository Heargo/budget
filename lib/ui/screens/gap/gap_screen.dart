import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/bank_connection.dart';
import '../../../application/entry.dart';
import '../../../application/gap_review.dart';
import '../../../domain/budget_error.dart';
import '../../../domain/model/account.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/pastel_card.dart';
import '../../widgets/segmented_toggle.dart';
import 'gap_logic.dart';

/// Balance gap review of one account: the bank history pointed against the
/// entries, and the actions that settle the differences.
class GapScreen extends ConsumerStatefulWidget {
  const GapScreen({super.key, required this.accountId});

  final String accountId;

  @override
  ConsumerState<GapScreen> createState() => _GapScreenState();
}

class _GapScreenState extends ConsumerState<GapScreen> {
  var _filter = GapFilter.todo;
  var _busy = false;

  /// Runs an action of the review, showing a progress indicator meanwhile.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  GapReviewNotifier get _notifier =>
      ref.read(gapReviewProvider(widget.accountId).notifier);

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final async = ref.watch(gapReviewProvider(widget.accountId));
    final account = (ref.watch(accountsProvider).value ?? const <Account>[])
        .where((a) => a.id == widget.accountId)
        .firstOrNull;
    final state = async.value;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    final Widget body;
    if (state != null) {
      body = _Content(
        state: state,
        filter: _filter,
        locale: locale,
        onFilter: (f) => setState(() => _filter = f),
        notifier: _notifier,
        run: _run,
      );
    } else if (async.hasError) {
      body = _ErrorBody(error: async.error!);
    } else {
      body = const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final open = state == null ? null : gapCount(state.review, GapFilter.todo);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottom),
          children: [
            Row(
              children: [
                Tooltip(
                  message: l10n.backTooltip,
                  child: Semantics(
                    button: true,
                    label: l10n.backTooltip,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.card,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: p.ink,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                if (_busy && state != null) ...[
                  const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                ],
                if (state != null)
                  Container(
                    key: const Key('gap.status'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: state.breakdown.isExplained ? p.a2 : p.a3,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      state.breakdown.isExplained
                          ? l10n.gapStatusDone
                          : l10n.gapStatusOpen(open!),
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: p.ink,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              l10n.gapTitle,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            if (account != null)
              Text(
                '${account.name} · ${account.number}',
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            const SizedBox(height: 16),
            body,
          ],
        ),
      ),
    );
  }
}

/// « 1er nov. » in French on the first of the month, « Nov 1 » in English.
String _sinceDate(DateTime d, String locale) => locale == 'fr' && d.day == 1
    ? '1er ${DateFormat.MMM(locale).format(d)}'
    : DateFormat.MMMd(locale).format(d);

class _ErrorBody extends ConsumerWidget {
  const _ErrorBody({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final expired = error is BankAuthExpired;
    return PastelCard(
      color: p.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            expired ? l10n.syncErrorExpired : l10n.syncErrorUnavailable,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          if (expired) ...[
            const SizedBox(height: 6),
            Text(
              l10n.gapErrorHint,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
            const SizedBox(height: 8),
            TextButton(
              key: const Key('gap.renew'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: p.ink,
              ),
              onPressed: () async {
                try {
                  await ref.read(bankConnectionProvider).renew();
                  ref.invalidate(bankValidUntilProvider);
                  ref.invalidate(bankAccessExpiredProvider);
                } on BudgetError {
                  if (context.mounted) {
                    showAppToast(
                      context,
                      l10n.bankConnectError,
                      kind: AppToastKind.warning,
                    );
                  }
                }
              },
              child: Text(l10n.settingsBankRenew),
            ),
          ],
        ],
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({
    required this.state,
    required this.filter,
    required this.locale,
    required this.onFilter,
    required this.notifier,
    required this.run,
  });

  final GapReviewState state;
  final GapFilter filter;
  final String locale;
  final ValueChanged<GapFilter> onFilter;
  final GapReviewNotifier notifier;
  final Future<void> Function(Future<void> Function()) run;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final review = state.review;
    final lines = gapLines(state, filter);
    final toConfirm = review.toConfirm.length;

    final days = <DateTime, List<GapLine>>{};
    for (final line in lines) {
      days.putIfAbsent(line.day, () => []).add(line);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryCard(state: state, locale: locale),
        const SizedBox(height: 16),
        Text(
          l10n.gapPeriod,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Container(
              height: 44,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: p.ink,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Text(
                DateFormat.yMMMM(locale).format(state.from),
                style: TextStyle(color: p.card, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              key: const Key('gap.period.back'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: p.ink,
              ),
              onPressed: state.canGoBack ? notifier.goBackOneMonth : null,
              child: Text(l10n.gapPeriodBack),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          l10n.gapTolerance,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: p.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        SegmentedToggle(
          labels: [for (final n in _tolerances) l10n.gapToleranceDays(n)],
          keys: [for (final n in _tolerances) Key('gap.tolerance.$n')],
          selected: _tolerances.indexOf(state.toleranceDays).clamp(0, 2),
          onSelect: (i) => notifier.setTolerance(_tolerances[i]),
        ),
        const SizedBox(height: 16),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in GapFilter.values) ...[
                _FilterPill(
                  key: Key('gap.filter.${f.name}'),
                  label: switch (f) {
                    GapFilter.todo => l10n.gapFilterTodo,
                    GapFilter.pending => l10n.gapFilterPending,
                    GapFilter.done => l10n.gapFilterDone,
                  },
                  count: gapCount(review, f),
                  selected: f == filter,
                  onTap: () => onFilter(f),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (filter == GapFilter.todo && toConfirm > 1)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                key: const Key('gap.confirmAll'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: p.ink,
                  side: BorderSide(color: p.outline),
                ),
                onPressed: () => run(notifier.confirmAll),
                child: Text(l10n.gapConfirmAll),
              ),
            ),
          ),
        if (lines.isEmpty)
          Padding(
            key: const Key('gap.empty'),
            padding: const EdgeInsets.all(32),
            child: Center(
              child: Text(switch (filter) {
                GapFilter.todo => l10n.gapEmptyTodo,
                GapFilter.pending => l10n.gapEmptyPending,
                GapFilter.done => l10n.gapEmptyDone,
              }, style: TextStyle(color: p.textSecondary)),
            ),
          ),
        for (final entry in days.entries) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Text(
              DateFormat.MMMEd(locale).format(entry.key),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
          ),
          for (final line in entry.value) ...[
            _LineCard(
              line: line,
              locale: locale,
              ignored: state.ignoredReferences,
              notifier: notifier,
              run: run,
            ),
            const SizedBox(height: 10),
          ],
        ],
      ],
    );
  }
}

const _tolerances = [3, 7, 15];

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final color = selected ? p.card : p.ink;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? p.ink : p.card,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w600, color: color),
            ),
            const SizedBox(width: 8),
            Text('$count', style: TextStyle(color: color)),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state, required this.locale});

  final GapReviewState state;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final review = state.review;
    final b = state.breakdown;

    Widget balance(String label, Money amount, Color color) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 11, color: p.textSecondary)),
            Text(
              amount.format(locale),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );

    Widget part(
      String key,
      Color color,
      String label,
      String hint,
      Money amount,
    ) => Padding(
      key: Key('gap.part.$key'),
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  hint,
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            amount.format(locale, signed: true),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );

    final done = gapCount(review, GapFilter.done);
    final total =
        done +
        gapCount(review, GapFilter.todo) +
        gapCount(review, GapFilter.pending);

    return PastelCard(
      color: p.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              balance(l10n.gapAppBalance, state.appBalance, p.soft),
              const SizedBox(width: 10),
              balance(l10n.gapBankBalance, state.bankBalance, p.bg),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            l10n.gapGapLabel,
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          Column(
            key: const Key('gap.gap'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                b.gap.format(locale, signed: true),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          if (b.gap.cents != 0)
            Text(
              b.gap.cents > 0 ? l10n.gapAppHigher : l10n.gapBankHigher,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
          if (b.missing.cents != 0)
            part(
              'missing',
              p.a1,
              l10n.gapPartMissing(review.missingInApp.length),
              l10n.gapPartMissingHint,
              b.missing,
            ),
          if (b.absent.cents != 0)
            part(
              'absent',
              p.a2,
              l10n.gapPartAbsent(review.absentFromBank.length),
              l10n.gapPartAbsentHint,
              b.absent,
            ),
          if (b.pending.cents != 0)
            part(
              'pending',
              p.a3,
              l10n.gapPartPending(review.pendingAtBank.length),
              l10n.gapPartPendingHint,
              b.pending,
            ),
          if (b.beforePeriod.cents != 0)
            part(
              'before',
              p.accent,
              l10n.gapPartBefore,
              l10n.gapPartBeforeHint,
              b.beforePeriod,
            ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total == 0 ? 1 : done / total,
              minHeight: 6,
              color: p.ink,
              backgroundColor: p.line,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.gapProgress(done, total, _sinceDate(state.from, locale)),
            style: TextStyle(fontSize: 11, color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _LineCard extends StatelessWidget {
  const _LineCard({
    required this.line,
    required this.locale,
    required this.ignored,
    required this.notifier,
    required this.run,
  });

  final GapLine line;
  final String locale;
  final Set<String> ignored;
  final GapReviewNotifier notifier;
  final Future<void> Function(Future<void> Function()) run;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final bank = line.bank;
    final entry = line.entry;

    final (kind, color, explanation) = switch (line.kind) {
      GapLineKind.toConfirm => (
        l10n.gapKindToConfirm,
        p.a3,
        l10n.gapExplainToConfirm,
      ),
      GapLineKind.pointed => (
        l10n.gapKindPointed,
        p.a2,
        l10n.gapExplainPointed,
      ),
      GapLineKind.confirmed => (
        l10n.gapKindConfirmed,
        p.a2,
        l10n.gapExplainConfirmed,
      ),
      GapLineKind.missing => (
        l10n.gapKindMissing,
        p.a1,
        l10n.gapExplainMissing,
      ),
      GapLineKind.absent => (l10n.gapKindAbsent, p.a1, l10n.gapExplainAbsent),
      GapLineKind.pending => (
        l10n.gapKindPending,
        p.a3,
        l10n.gapExplainPending,
      ),
    };

    Widget row(
      String tag,
      Color background,
      String label,
      DateTime date,
      Money amount, {
      bool mono = false,
      String? note,
    }) => Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(
              tag,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: p.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: mono
                      ? const TextStyle(fontFamily: 'monospace', fontSize: 12)
                      : null,
                ),
                Text(
                  DateFormat.MMMd(locale).format(date),
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
                if (note != null)
                  Text(
                    note,
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
              ],
            ),
          ),
          Text(
            amount.format(locale),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );

    Widget button(String label, VoidCallback onTap, {bool primary = false}) {
      const size = Size(48, 48);
      final child = FittedBox(fit: BoxFit.scaleDown, child: Text(label));
      return Expanded(
        child: primary
            ? FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: size,
                  backgroundColor: p.ink,
                  foregroundColor: p.card,
                ),
                onPressed: onTap,
                child: child,
              )
            : OutlinedButton(
                style: OutlinedButton.styleFrom(
                  minimumSize: size,
                  foregroundColor: p.ink,
                  side: BorderSide(color: p.outline),
                ),
                onPressed: onTap,
                child: child,
              ),
      );
    }

    final buttons = switch (line.kind) {
      GapLineKind.toConfirm when entry != null && bank != null => [
        button(
          l10n.gapConfirm,
          () => run(() => notifier.confirm(entry, bank)),
          primary: true,
        ),
        const SizedBox(width: 8),
        button(l10n.gapReject, () => run(() => notifier.reject(entry, bank))),
      ],
      GapLineKind.pointed when entry != null && bank != null => [
        button(l10n.gapUnlink, () => run(() => notifier.unlink(entry, bank))),
      ],
      _ => const <Widget>[],
    };

    return PastelCard(
      key: Key('gap.row.${line.key}'),
      color: p.card,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  kind,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (line.offsetDays != 0) ...[
                const SizedBox(width: 8),
                Text(
                  l10n.gapOffset(
                    line.offsetDays > 0
                        ? '+${line.offsetDays}'
                        : '−${line.offsetDays.abs()}',
                  ),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          if (bank != null)
            row(
              l10n.syncBank,
              p.bg,
              bank.rawLabel,
              bank.bookingDate,
              bank.amount,
              mono: true,
              note: ignored.contains(bank.reference)
                  ? l10n.gapIgnoredAtSync
                  : null,
            ),
          if (entry != null)
            row(l10n.syncEntry, p.soft, entry.label, entry.date, entry.amount),
          const SizedBox(height: 10),
          Text(
            explanation,
            style: TextStyle(fontSize: 13, color: p.textSecondary),
          ),
          if (line.nearestEntryDays case final days?)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.gapSameAmountAt(days),
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ),
          if (buttons.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(children: buttons),
          ],
        ],
      ),
    );
  }
}
