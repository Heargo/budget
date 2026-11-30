import 'package:budget/application/palette.dart';
import 'package:budget/application/settings.dart';
import 'package:budget/domain/palette_id.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

Color _background(WidgetTester tester) =>
    tester.widget<ColoredBox>(find.byKey(const Key('app.background'))).color;

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

void main() {
  testWidgets('choosing Sunset changes the app background to #F7F4F3', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(_background(tester), const Color(0xFFF4F3F7));
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('settings.palette.sunset')));
    await tester.pumpAndSettle();

    expect(_background(tester), const Color(0xFFF7F4F3));
    expect(
      await _container(tester).read(paletteProvider.future),
      PaletteId.sunset,
    );
  });

  testWidgets('the category groups show their counts', (tester) async {
    await pumpApp(tester);
    await _openSettings(tester);

    expect(find.text('Dépenses · 8'), findsOneWidget);
    expect(find.text('Revenus · 3'), findsOneWidget);
  });

  testWidgets('"+ Ajouter" of Revenus opens the sheet on the Revenu type', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('settings.addCategory.income')));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle catégorie'), findsOneWidget);
    // An income category has no budget field.
    expect(find.widgetWithText(TextField, 'Budget mensuel'), findsNothing);
  });

  testWidgets('"+ Ajouter" of Dépenses opens the sheet on the Dépense type', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openSettings(tester);

    await tester.tap(find.byKey(const Key('settings.addCategory.expense')));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle catégorie'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'Budget mensuel'), findsOneWidget);
  });

  testWidgets('the switches are labelled and persist their value', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openSettings(tester);
    expect(find.text('Synchro au lancement'), findsOneWidget);
    expect(find.text('Verrouillage biométrique'), findsOneWidget);
    final container = _container(tester);
    final launchBefore = await container.read(syncOnLaunchProvider.future);
    final lockBefore = await container.read(biometricLockProvider.future);

    await tester.tap(find.byKey(const Key('settings.syncOnLaunch')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings.biometricLock')));
    await tester.pumpAndSettle();

    expect(await container.read(syncOnLaunchProvider.future), !launchBefore);
    expect(await container.read(biometricLockProvider.future), !lockBefore);
  });

  testWidgets('there is no "Synchro quotidienne" switch any more', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openSettings(tester);

    expect(find.text('Synchro quotidienne'), findsNothing);
    expect(find.byKey(const Key('settings.dailySync')), findsNothing);
  });

  testWidgets('"Synchro au lancement" is on by default', (tester) async {
    await pumpApp(tester);
    await _openSettings(tester);

    expect(
      tester
          .widget<Switch>(find.byKey(const Key('settings.syncOnLaunch')))
          .value,
      isTrue,
    );
  });

  testWidgets('the bank access card says it is not configured', (tester) async {
    await pumpApp(tester);
    await _openSettings(tester);

    expect(find.text('Accès bancaire'), findsOneWidget);
    expect(find.text('Non configuré'), findsOneWidget);
  });
}
