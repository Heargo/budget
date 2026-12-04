import 'package:material_ui/material_ui.dart';

import '../../../application/gap_review.dart';
import '../../../domain/money.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import 'gap_actions.dart';
import 'gap_line_card.dart';
import 'gap_logic.dart';

/// The bar kept above the list while a line is being matched.
class GapPickBanner extends StatelessWidget {
  const GapPickBanner({
    super.key,
    required this.picked,
    required this.onCancel,
  });

  final GapLine picked;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    return Container(
      key: const Key('gap.pick.banner'),
      color: p.bg,
      padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              picked.bank != null ? l10n.gapPickBank : l10n.gapPickEntry,
              style: TextStyle(fontWeight: FontWeight.w700, color: p.ink),
            ),
          ),
          TextButton(
            key: const Key('gap.pick.cancel'),
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: p.ink,
            ),
            onPressed: onCancel,
            child: Text(l10n.cancelButton),
          ),
        ],
      ),
    );
  }
}

/// What sets [candidate] apart from [picked], in words.
String pickComparison(
  AppLocalizations l10n,
  String locale,
  GapLine picked,
  GapLine candidate,
) {
  final gap = pickGap(picked, candidate);
  if (gap != 0) return l10n.gapCompareGap(Money(gap).format(locale));
  final days = pickDays(picked, candidate);
  return days == 0
      ? l10n.gapCompareSameDay
      : l10n.gapCompareSameAmount('$days');
}

/// The candidates of [picked]: the six closest, the others on demand.
class GapPickList extends StatefulWidget {
  const GapPickList({
    super.key,
    required this.state,
    required this.picked,
    required this.locale,
    required this.onAssociate,
  });

  final GapReviewState state;
  final GapLine picked;
  final String locale;
  final Future<void> Function(GapLine picked, GapLine candidate) onAssociate;

  @override
  State<GapPickList> createState() => _GapPickListState();
}

class _GapPickListState extends State<GapPickList> {
  static const _shown = 6;
  var _all = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final candidates = pickCandidates(widget.state, widget.picked);
    final visible = _all ? candidates : candidates.take(_shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GapLineCard(
          line: widget.picked,
          locale: widget.locale,
          ignored: widget.state.ignoredReferences,
        ),
        const SizedBox(height: 12),
        Text(
          l10n.gapPickHint,
          style: TextStyle(fontSize: 13, color: p.textSecondary),
        ),
        const SizedBox(height: 12),
        for (final candidate in visible) ...[
          GapCandidateCard(
            picked: widget.picked,
            candidate: candidate,
            locale: widget.locale,
            ignored: widget.state.ignoredReferences,
            badge: pickBadge(widget.state, candidate),
            onMatch: () => widget.onAssociate(widget.picked, candidate),
          ),
          const SizedBox(height: 10),
        ],
        if (!_all && candidates.length > _shown)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              key: const Key('gap.pick.more'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: p.ink,
              ),
              onPressed: () => setState(() => _all = true),
              child: Text(l10n.gapPickMore(candidates.length - _shown)),
            ),
          ),
      ],
    );
  }
}

/// A line offered while matching [picked].
class GapCandidateCard extends StatelessWidget {
  const GapCandidateCard({
    super.key,
    required this.picked,
    required this.candidate,
    required this.badge,
    required this.locale,
    required this.ignored,
    required this.onMatch,
  });

  final GapLine picked;
  final GapLine candidate;
  final GapPickBadge badge;
  final String locale;
  final Set<String> ignored;
  final VoidCallback onMatch;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GapLineCard(
      line: candidate,
      locale: locale,
      ignored: ignored,
      comparison: pickComparison(l10n, locale, picked, candidate),
      badge: switch (badge) {
        GapPickBadge.none => null,
        GapPickBadge.linked => l10n.gapBadgeLinked,
        GapPickBadge.outOfPeriod => l10n.gapBadgeOutOfPeriod,
      },
      note: pickLinkedNote(l10n, locale, candidate),
      actions: Row(
        children: [
          gapButton(
            context,
            l10n.gapActionAssociateHere,
            onMatch,
            primary: badge != GapPickBadge.linked,
          ),
        ],
      ),
    );
  }
}
