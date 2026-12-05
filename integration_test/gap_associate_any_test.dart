import 'package:budget/application/providers.dart';
import 'package:budget/domain/clock.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';

import '../test/helpers/gap_review_setup.dart';
import '../test/helpers/pump_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Correction d\'écart › Associer… sur une manquante › une saisie '
      'déjà liée perd son lien et sa transaction redevient manquante', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await gapHarness(linked: const [gapAccount]);
    await h.container.read(bankSyncRepositoryProvider).replaceOpenItems([
      const BalanceGapItem(
        accountId: gapAccount,
        bankBalance: mockBankBalance,
        appBalance: mockAppBalance,
      ),
    ]);
    // Unmount before the database closes, or a failure hangs on open Drift streams.
    addTearDown(() => tester.pumpWidget(const SizedBox()));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(h.db),
          clockProvider.overrideWithValue(FixedClock(testNow)),
          bankSourceProvider.overrideWithValue(h.source),
        ],
        child: const BudgetApp(locale: Locale('fr')),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Comptes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('account.edit.$gapAccount')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Pointer avec la banque'));
    await tester.tap(find.text('Pointer avec la banque'));
    await tester.pumpAndSettle();

    Finder inRow(String key, Finder f) =>
        find.descendant(of: find.byKey(Key('gap.row.$key')), matching: f);

    await tester.ensureVisible(inRow('b8', find.text('Associer…')));
    await tester.tap(inRow('b8', find.text('Associer…')));
    await tester.pumpAndSettle();

    expect(find.text('Voir 7 autres opérations'), findsOneWidget);
    expect(inRow('a8', find.text('Déjà liée')), findsOneWidget);
    expect(
      inRow('a8', find.textContaining('Liée à CB SUMUP *CHEZ PAUL')),
      findsOneWidget,
    );

    await tester.ensureVisible(inRow('a8', find.text('Associer ici')));
    await tester.tap(inRow('a8', find.text('Associer ici')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('gap.pick.cancel')), findsNothing);
    expect(find.byKey(const Key('gap.row.b7')), findsOneWidget);
    expect(find.byKey(const Key('gap.row.b8')), findsNothing);
  });
}
