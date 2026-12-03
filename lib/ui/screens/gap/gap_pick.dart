import 'package:material_ui/material_ui.dart';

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

/// A free line offered while matching [picked].
class GapCandidateCard extends StatelessWidget {
  const GapCandidateCard({
    super.key,
    required this.picked,
    required this.candidate,
    required this.locale,
    required this.ignored,
    required this.onMatch,
  });

  final GapLine picked;
  final GapLine candidate;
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
      actions: Row(
        children: [
          gapButton(
            context,
            l10n.gapActionAssociateHere,
            onMatch,
            primary: true,
          ),
        ],
      ),
    );
  }
}
