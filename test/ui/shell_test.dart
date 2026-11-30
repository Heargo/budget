import 'package:budget/application/palette.dart';
import 'package:budget/ui/app.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

/// The background color actually painted by the (first) visible [Scaffold].
Color _screenBackground(WidgetTester tester) {
  final finder = find.byType(Scaffold).first;
  final scaffold = tester.widget<Scaffold>(finder);
  return scaffold.backgroundColor ??
      Theme.of(tester.element(finder)).scaffoldBackgroundColor;
}

void main() {
  testWidgets('the screen background is the Pastel bg by default', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(_screenBackground(tester), const Color(0xFFF4F3F7));
  });

  testWidgets('selecting Ocean changes the screen background to #F3F5F7', (
    tester,
  ) async {
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(BudgetApp)),
    );

    await container.read(paletteProvider.notifier).select(PaletteId.ocean);
    await tester.pumpAndSettle();

    expect(_screenBackground(tester), const Color(0xFFF3F5F7));
  });

  testWidgets('the app opens on Accueil', (tester) async {
    await pumpApp(tester);
    expect(find.text('Dépenses du mois'), findsOneWidget);
  });

  testWidgets('each bar entry opens its screen', (tester) async {
    await pumpApp(tester);

    const entries = {
      'Statistiques': 'Statistiques',
      'Comptes': 'Mes comptes',
      'Synchro': 'Régularisation',
      'Accueil': 'Dépenses du mois',
    };
    for (final MapEntry(key: tooltip, value: title) in entries.entries) {
      await tester.tap(find.byTooltip(tooltip));
      await tester.pumpAndSettle();
      expect(find.text(title), findsOneWidget, reason: 'after "$tooltip"');
    }
  });

  testWidgets('the central + opens "Nouvelle opération"', (tester) async {
    await pumpApp(tester);

    await tester.tap(find.byTooltip('Ajouter une opération'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle opération'), findsOneWidget);
  });
}
