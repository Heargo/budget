import 'package:budget/application/providers.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/sync_setup.dart';

/// Lets Drift's real-time work finish: a sync runs several queries, each
/// needing a real event-loop turn, then settles the frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Opens the Synchro tab on a database synced at [syncedAt].
Future<FakeBankSource> _pumpSync(
  WidgetTester tester, {
  DateTime? syncedAt,
}) async {
  tester.view.physicalSize = const Size(800, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final source = fiveCasesSource();
  final db = (await tester.runAsync(
    () => syncedDemoDatabase(source: source, syncedAt: syncedAt),
  ))!;
  await pumpApp(
    tester,
    database: db,
    overrides: [bankSourceProvider.overrideWithValue(source)],
  );
  await _settle(tester);
  await tester.tap(find.byTooltip('Synchro').last);
  await _settle(tester);
  return source;
}

Finder _barBadge(String count) => find.descendant(
  of: find.byTooltip('Synchro').last,
  matching: find.text(count),
);

void main() {
  testWidgets('five items, "5 à vérifier" and a bar badge "5"', (tester) async {
    await _pumpSync(tester);

    expect(find.text('Régularisation'), findsOneWidget);
    expect(find.text('5 à vérifier'), findsOneWidget);
    expect(_barBadge('5'), findsOneWidget);
    for (final kind in [
      'Nouvelle transaction',
      'Écart de montant',
      'Libellé à lier',
      'Virement interne',
      'Saisie non trouvée',
    ]) {
      expect(find.text(kind), findsOneWidget);
    }
    expect(find.text('BANQUE'), findsWidgets);
    expect(find.text('SAISIE'), findsWidgets);
    expect(find.text('Règles apprises'), findsOneWidget);
  });

  testWidgets('the black card shows the source, counters and the sync button', (
    tester,
  ) async {
    await _pumpSync(tester);

    expect(find.text('Rapprochées auto'), findsOneWidget);
    expect(find.text('À vérifier'), findsOneWidget);
    expect(find.text('Règles'), findsOneWidget);
    expect(find.text('Synchroniser maintenant'), findsOneWidget);
    expect(find.text("Dernière synchro aujourd'hui 10:00"), findsOneWidget);
  });

  testWidgets(
    '"Corriger à 54,00\u00a0€" resolves the item and fixes the amount',
    (tester) async {
      await _pumpSync(tester);

      await tester.tap(find.text('Corriger à 54,00\u00a0€'));
      await _settle(tester);

      expect(
        find.text('Montant corrigé à 54,00\u00a0€ et lié'),
        findsOneWidget,
      );
      expect(find.text('Corriger à 54,00\u00a0€'), findsNothing);
      expect(find.text('4 à vérifier'), findsOneWidget);
      expect(_barBadge('4'), findsOneWidget);

      await tester.tap(find.byTooltip('Accueil').first);
      await _settle(tester);
      expect(find.text('Le Petit Bis'), findsOneWidget);
      expect(find.text('−54,00\u00a0€'), findsOneWidget);
      expect(find.text('−45,00\u00a0€'), findsNothing);
    },
  );

  testWidgets('"Lier + créer une règle" adds the rule to the list', (
    tester,
  ) async {
    await _pumpSync(tester);
    expect(find.text('Abonnements'), findsNothing);

    await tester.tap(find.text('Lier + créer une règle'));
    await _settle(tester);

    expect(
      find.text('Lié · règle créée pour les prochaines synchros'),
      findsOneWidget,
    );
    expect(find.text('Abonnements'), findsOneWidget);
    expect(find.text('4 à vérifier'), findsOneWidget);
  });

  testWidgets('"Synchroniser maintenant" runs the sync and refreshes the '
      'last sync date', (tester) async {
    final source = await _pumpSync(
      tester,
      syncedAt: DateTime(2026, 11, 27, 6, 2),
    );
    expect(find.text("Dernière synchro aujourd'hui 06:02"), findsOneWidget);
    source.add(
      BankTransaction(
        reference: 'new-1',
        accountId: 'acc-current',
        bookingDate: DateTime(2026, 11, 27),
        amount: const Money(-1250),
        rawLabel: 'CB NEW SHOP 27/11',
      ),
    );

    await tester.tap(find.text('Synchroniser maintenant'));
    await _settle(tester);

    expect(find.text("Dernière synchro aujourd'hui 10:00"), findsOneWidget);
    expect(find.text("Dernière synchro aujourd'hui 06:02"), findsNothing);
    expect(find.text('6 à vérifier'), findsOneWidget);
    expect(_barBadge('6'), findsOneWidget);
  });

  testWidgets('"Tout est à jour" once every item is resolved', (tester) async {
    await _pumpSync(tester);

    for (final action in [
      'Ajouter',
      'Corriger à 54,00\u00a0€',
      'Lier',
      'Lier en virement',
      'Payé en espèces',
    ]) {
      await tester.tap(find.text(action));
      await _settle(tester);
    }

    expect(find.text('Tout est à jour'), findsOneWidget);
    expect(find.textContaining('à vérifier'), findsNothing);
    expect(_barBadge('0'), findsNothing);
  });
}
