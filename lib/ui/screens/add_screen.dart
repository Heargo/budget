import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'placeholder_screen.dart';

/// Provisional "Nouvelle opération" screen, opened by the central "+".
class AddScreen extends StatelessWidget {
  const AddScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Stack(
        children: [
          PlaceholderScreen(title: l10n.newTransactionTitle),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: l10n.closeTooltip,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
