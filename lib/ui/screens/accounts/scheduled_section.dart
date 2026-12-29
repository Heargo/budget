import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart' hide Interval;

import '../../../application/entry.dart';
import '../../../application/forecast.dart';
import '../../../application/providers.dart';
import '../../../application/sharing.dart';
import '../../../domain/model/account.dart';
import '../../../domain/model/scheduled_payment.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/dashed_border_painter.dart';
import '../../widgets/habit_actions.dart';
import '../../widgets/operation_dialogs.dart';
import '../../widgets/scheduled_labels.dart';
import '../../widgets/shown_label.dart';
import '../add/add_screen.dart';

/// "Programmés · account": the selected account's scheduled payments, by
/// next due date, and the button that adds one.
class ScheduledSection extends ConsumerWidget {
  const ScheduledSection({super.key, required this.account, this.onSeeAll});

  final Account account;

  /// Opens the full list (navigation is the shell's job).
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final all =
        ref.watch(scheduledPaymentsProvider).value ??
        const <ScheduledPayment>[];
    final entries = [
      for (final (i, s) in all.indexed)
        if (s.accountId == account.id && s.active) (i, s),
    ]..sort((a, b) => _compare(a, b));
    final habits = [
      for (final h
          in ref.watch(annualHabitsProvider).value ??
              const <AnnualHabitState>[])
        if (h.habit.accountId == account.id) h,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.scheduledTitle(account.name),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: p.ink,
                ),
              ),
            ),
            TextButton(
              key: const Key('scheduled.all'),
              onPressed: onSeeAll,
              child: Text(
                l10n.scheduledSeeAll,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (entries.isNotEmpty || habits.isNotEmpty)
          Container(
            decoration: BoxDecoration(
              color: p.card,
              borderRadius: BorderRadius.circular(24),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (n, (_, s)) in entries.indexed) ...[
                  if (n > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 16,
                      endIndent: 16,
                      color: p.bg,
                    ),
                  _ScheduledRow(payment: s),
                ],
                for (final (n, h) in habits.indexed) ...[
                  if (n > 0 || entries.isNotEmpty)
                    Divider(
                      height: 1,
                      thickness: 1,
                      indent: 16,
                      endIndent: 16,
                      color: p.bg,
                    ),
                  _HabitRow(state: h),
                ],
              ],
            ),
          ),
        if (entries.isNotEmpty || habits.isNotEmpty) const SizedBox(height: 12),
        _AddScheduledButton(
          label: l10n.scheduledAddButton,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  AddScreen(startRepeating: true, accountId: account.id),
            ),
          ),
        ),
      ],
    );
  }

  static int _compare((int, ScheduledPayment) a, (int, ScheduledPayment) b) {
    final da = a.$2.nextDue;
    final db = b.$2.nextDue;
    if (da == null || db == null) {
      if (da == db) return a.$1.compareTo(b.$1);
      return da == null ? 1 : -1;
    }
    final c = da.compareTo(db);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  }
}

/// An annual habit in the scheduled list, keyed `habit.<AnnualHabit.key>`.
class _HabitRow extends ConsumerWidget {
  const _HabitRow({required this.state});

  final AnnualHabitState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habit = state.habit;
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final years = [
      for (final y in habit.occurrences.keys.toList()..sort()) '$y',
    ];
    final seen = years.length < 2
        ? years.join()
        : l10n.habitYearsAnd(
            years.sublist(0, years.length - 1).join(', '),
            years.last,
          );
    final start = DateTime(2001, habit.window.month, habit.window.startDay);
    return Dismissible(
      key: Key('habit.${habit.key}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => deleteHabitWithUndo(
        context,
        ref,
        habitKey: habit.key,
        wasEnabled: state.enabled,
      ),
      background: Container(
        color: p.negative,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline_rounded, color: p.card),
      ),
      child: Container(
        color: p.card,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: p.a3, shape: BoxShape.circle),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${start.day}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    DateFormat.MMM(locale).format(start),
                    style: TextStyle(fontSize: 9, height: 1.1, color: p.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.label,
                    style: TextStyle(fontSize: 14, color: p.ink),
                  ),
                  Text(
                    l10n.habitSeen(seen),
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            Text(
              (-habit.estimate).format(locale, signed: true),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduledRow extends ConsumerWidget {
  const _ScheduledRow({required this.payment});

  final ScheduledPayment payment;

  String _kind(AppLocalizations l10n) => scheduledKindLabel(l10n, payment.kind);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final due = payment.nextDue;
    final badge = switch (payment.kind) {
      ScheduledPaymentKind.income || ScheduledPaymentKind.transfer => p.a2,
      ScheduledPaymentKind.subscription => p.a3,
      ScheduledPaymentKind.bill => p.a1,
    };
    final frequency = scheduledFrequencyLabel(l10n, payment.recurrence);
    final income = payment.amount.cents > 0;
    // Its deletion belongs to the other phone while the account is shared.
    // Locked until the share is known.
    final lone = isLoneTransfer(payment);
    final share = lone ? ref.watch(sharingStateProvider).value : null;
    final locked = lone && lockedByShare(share, payment.accountId);
    return Dismissible(
      key: Key('scheduled.${payment.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        if (!locked) return confirmDeleteScheduled(context);
        showAppToast(context, l10n.sharedLockHint, kind: AppToastKind.warning);
        return false;
      },
      onDismissed: (_) =>
          ref.read(scheduledPaymentRepositoryProvider).delete(payment.id),
      background: Container(
        color: p.negative,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Icon(Icons.delete_outline_rounded, color: p.card),
      ),
      child: Container(
        color: p.card,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    due == null ? '' : '${due.day}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      height: 1,
                      color: p.ink,
                    ),
                  ),
                  Text(
                    due == null ? '' : DateFormat.MMM(locale).format(due),
                    style: TextStyle(fontSize: 9, height: 1.1, color: p.ink),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shownLabel(AppLocalizations.of(context), payment.label),
                    style: TextStyle(fontSize: 14, color: p.ink),
                  ),
                  Text(
                    l10n.scheduledTypeFrequency(_kind(l10n), frequency),
                    style: TextStyle(fontSize: 11, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            Text(
              payment.amount.format(locale, signed: true),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: income ? p.positive : p.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddScheduledButton extends StatelessWidget {
  const _AddScheduledButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onPressed,
      child: CustomPaint(
        painter: DashedBorderPainter(color: p.textSecondary, radius: 22),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: p.ink,
            ),
          ),
        ),
      ),
    );
  }
}
