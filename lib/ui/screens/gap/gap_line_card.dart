import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/pastel_card.dart';
import 'gap_logic.dart';

/// One card of the review: the bank transaction and the entry of a line, what
/// it means, and the [actions] that settle it.
class GapLineCard extends StatelessWidget {
  const GapLineCard({
    super.key,
    required this.line,
    required this.locale,
    required this.ignored,
    this.actions,
    this.comparison,
    this.badge,
    this.note,
  });

  final GapLine line;
  final String locale;
  final Set<String> ignored;
  final Widget? actions;

  /// How this candidate compares to the picked line, in selection mode.
  final String? comparison;

  /// Pill on the right of the header, in selection mode.
  final String? badge;

  /// What associating to this candidate undoes.
  final String? note;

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
              if (badge != null) ...[
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: p.bg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    badge!,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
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
          if (comparison != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                comparison!,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.ink,
                ),
              ),
            ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                note!,
                style: TextStyle(fontSize: 13, color: p.textSecondary),
              ),
            ),
          if (actions != null) ...[const SizedBox(height: 12), actions!],
        ],
      ),
    );
  }
}
