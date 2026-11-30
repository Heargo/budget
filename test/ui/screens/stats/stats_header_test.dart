import 'package:budget/application/dashboard/account_filter.dart';
import 'package:budget/domain/forecast/account_filter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

Future<void> _openStats(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Statistiques'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the header filter button shows "Tous les comptes"', (
    tester,
  ) async {
    await pumpApp(tester);
    await _openStats(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('stats.filter')),
        matching: find.text('Tous les comptes'),
      ),
      findsOneWidget,
    );
    expect(find.text('Statistiques'), findsWidgets);
  });

  testWidgets('the header follows the account filter', (tester) async {
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    container
        .read(accountFilterProvider.notifier)
        .select(const AccountFilter.account('acc-joint'));
    await _openStats(tester);

    expect(
      find.descendant(
        of: find.byKey(const Key('stats.filter')),
        matching: find.text('Compte joint'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the back button returns to the home tab', (tester) async {
    await pumpApp(tester);
    await _openStats(tester);

    await tester.tap(find.byKey(const Key('stats.back')));
    await tester.pumpAndSettle();

    expect(find.text('Dépenses du mois'), findsOneWidget);
  });

  testWidgets('the settings button opens Réglages', (tester) async {
    await pumpApp(tester);
    await _openStats(tester);

    await tester.tap(find.byKey(const Key('stats.settings')));
    await tester.pumpAndSettle();

    expect(find.text('Dépenses · 8'), findsOneWidget);
  });

  testWidgets('header buttons have a tooltip and are at least 48 dp', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpApp(tester);
    await _openStats(tester);

    for (final key in ['stats.back', 'stats.settings']) {
      final size = tester.getSize(find.byKey(Key(key)));
      expect(size.width, greaterThanOrEqualTo(48), reason: key);
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
    }
    expect(find.byTooltip('Retour'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('stats.settings')),
        matching: find.byIcon(Icons.tune_rounded),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Retour')),
      matchesSemantics(isButton: true, hasTapAction: true),
    );
    handle.dispose();
  });
}
