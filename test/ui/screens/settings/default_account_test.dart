import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/application/default_account.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/data/repositories/drift_settings_repository.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:budget/domain/settings_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Réglages'));
  await tester.pumpAndSettle();
}

Future<void> _show(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Finder _inSheet(String text) =>
    find.descendant(of: find.byType(BottomSheet), matching: find.text(text));

void main() {
  testWidgets('the section "Comptes et budget" shows both rows, the default '
      'account being Compte courant at install', (tester) async {
    await pumpApp(tester);
    await _openSettings(tester);
    await _show(tester, const Key('settings.defaultAccount'));

    expect(find.text('Comptes et budget'), findsOneWidget);
    expect(find.text('Compte par défaut'), findsWidgets);
    expect(find.text('Accueil ouvert sur'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('settings.defaultAccount')),
        matching: find.text('Compte courant'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('settings.homeFilter')), findsOneWidget);
  });

  testWidgets('the row opens the account sheet; choosing Compte joint '
      'stores it and shows it', (tester) async {
    final db = await pumpApp(tester);
    await _openSettings(tester);
    await _show(tester, const Key('settings.defaultAccount'));

    await tester.tap(find.byKey(const Key('settings.defaultAccount')));
    await tester.pumpAndSettle();
    expect(find.text('Choisir un compte'), findsOneWidget);
    await tester.tap(_inSheet('Compte joint'));
    await tester.pumpAndSettle();

    expect(find.text('Choisir un compte'), findsNothing);
    expect(
      find.descendant(
        of: find.byKey(const Key('settings.defaultAccount')),
        matching: find.text('Compte joint'),
      ),
      findsOneWidget,
    );
    final stored = await tester.runAsync(
      () => DriftSettingsRepository(db).watchDefaultAccountId().first,
    );
    expect(stored, DemoData.jointAccountId);
  });

  testWidgets('choosing "Compte par défaut" in Accueil ouvert sur stores '
      '"default"', (tester) async {
    final db = await pumpApp(tester);
    await _openSettings(tester);
    await _show(tester, const Key('settings.homeFilter'));

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('settings.homeFilter')),
        matching: find.text('Compte par défaut'),
      ),
    );
    await tester.pumpAndSettle();

    final stored = await tester.runAsync(
      () => DriftSettingsRepository(db).watchHomeAccountFilter().first,
    );
    expect(stored, HomeAccountFilter.defaultAccount);
  });

  testWidgets('the home filter row offers "Tous les comptes" and '
      '"Compte par défaut"', (tester) async {
    await pumpApp(tester);
    await _openSettings(tester);
    await _show(tester, const Key('settings.homeFilter'));

    for (final label in ['Tous les comptes', 'Compte par défaut']) {
      expect(
        find.descendant(
          of: find.byKey(const Key('settings.homeFilter')),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('English labels', (tester) async {
    await pumpApp(tester, locale: const Locale('en'));
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await _show(tester, const Key('settings.defaultAccount'));

    expect(find.text('Accounts and budget'), findsOneWidget);
    expect(find.text('Default account'), findsWidgets);
    expect(find.text('Open home on'), findsOneWidget);
  });

  testWidgets('with "default" stored, the home and the Statistiques are '
      'filtered on Joint at launch, and the pills still change it', (
    tester,
  ) async {
    // A fresh launch: the settings are stored before the app starts.
    final db = (await tester.runAsync(() async {
      final db = await demoDatabase();
      final settings = DriftSettingsRepository(db);
      await settings.setDefaultAccountId(DemoData.jointAccountId);
      await settings.setHomeAccountFilter(HomeAccountFilter.defaultAccount);
      return db;
    }))!;
    await pumpApp(tester, database: db);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );

    expect(container.read(defaultAccountIdProvider), DemoData.jointAccountId);
    expect(
      container.read(accountFilterProvider),
      const AccountFilter.account(DemoData.jointAccountId),
    );
    await tester.tap(find.byTooltip('Statistiques'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('stats.filter')),
        matching: find.text('Compte joint'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('stats.back')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Livret'));
    await tester.pumpAndSettle();
    expect(
      container.read(accountFilterProvider),
      const AccountFilter.account(DemoData.savingsAccountId),
    );
  });
}
