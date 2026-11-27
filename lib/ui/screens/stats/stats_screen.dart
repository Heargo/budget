import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/segmented_toggle.dart';
import 'evolution_tab.dart';

/// The statistics tab; only the "Evolution" tab exists for now.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
        children: [
          Text(
            l10n.statsTitle,
            style: TextStyle(
              fontSize: 31,
              fontWeight: FontWeight.w700,
              color: context.palette.ink,
            ),
          ),
          const SizedBox(height: 18),
          SegmentedToggle(
            labels: [l10n.statsTabEvolution],
            selected: 0,
            onSelect: (_) {},
          ),
          const SizedBox(height: 18),
          const EvolutionTab(),
        ],
      ),
    );
  }
}
