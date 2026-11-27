import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../application/navigation.dart';
import '../../../l10n/app_localizations.dart';
import '../../theme/palettes.dart';
import '../../widgets/segmented_toggle.dart';
import 'categories_tab.dart';
import 'evolution_tab.dart';

/// The statistics tab: "Evolution" and "Categories" tabs.
class StatsScreen extends ConsumerWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tab = ref.watch(statsTabProvider);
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
            labels: [l10n.statsTabEvolution, l10n.statsTabCategories],
            selected: tab,
            onSelect: ref.read(statsTabProvider.notifier).select,
          ),
          const SizedBox(height: 18),
          if (tab == 0) const EvolutionTab() else const CategoriesTab(),
        ],
      ),
    );
  }
}
