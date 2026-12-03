import 'package:material_ui/material_ui.dart';

import '../../../application/gap_review.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/pastel_card.dart';
import 'gap_actions.dart';
import 'gap_adjust_dialog.dart';

/// The part of the gap that lies before the period: go back one more month
/// or, as a last resort, adjust the balance.
class GapBeforeCard extends StatelessWidget {
  const GapBeforeCard({
    super.key,
    required this.state,
    required this.locale,
    required this.notifier,
    required this.run,
  });

  final GapReviewState state;
  final String locale;
  final GapReviewNotifier notifier;
  final GapRun run;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final l10n = AppLocalizations.of(context);
    final before = state.breakdown.beforePeriod;
    final adjustment = -before;

    Future<void> adjust() async {
      final categoryId = await showGapAdjustDialog(context, amount: adjustment);
      if (categoryId == null || !context.mounted) return;
      await run(
        () => notifier.adjust(adjustment, categoryId, l10n.gapAdjustLabel),
      );
      if (context.mounted) {
        showAppToast(context, l10n.gapAdjustTitle, kind: AppToastKind.success);
      }
    }

    return PastelCard(
      color: p.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.gapUnexplained(before.abs().format(locale)),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.gapPartBeforeHint,
            style: TextStyle(fontSize: 12, color: p.textSecondary),
          ),
          const SizedBox(height: 12),
          if (state.canGoBack)
            Row(
              children: [
                gapButton(
                  context,
                  l10n.gapPeriodBack,
                  notifier.goBackOneMonth,
                  key: const Key('gap.before.back'),
                ),
              ],
            )
          else
            Text(
              l10n.gapNoOlderHistory,
              style: TextStyle(fontSize: 13, color: p.textSecondary),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              gapButton(
                context,
                l10n.gapAdjustButton(adjustment.format(locale, signed: true)),
                adjust,
                primary: true,
                key: const Key('gap.adjust'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
