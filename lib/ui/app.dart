import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../application/palette.dart';
import '../l10n/app_localizations.dart';
import 'shell.dart';
import 'theme/budget_theme.dart';
import 'theme/palettes.dart';

/// Root widget: localization, theme and the home screen.
class BudgetApp extends ConsumerWidget {
  const BudgetApp({super.key, this.locale});

  /// Forces a locale (tests); otherwise the system locale, falling back to French.
  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(paletteProvider).value ?? PaletteId.pastel;
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: BudgetTheme.of(Palettes.of(id)),
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      localeResolutionCallback: (device, supported) {
        for (final l in supported) {
          if (l.languageCode == device?.languageCode) return l;
        }
        return const Locale('fr');
      },
      home: const Shell(),
    );
  }
}
