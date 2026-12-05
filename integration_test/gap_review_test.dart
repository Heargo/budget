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

  testWidgets(
    'Comptes › Pointer avec la banque › C\'est la même › la ligne est '
    'dans Pointées',
    (tester) async {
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
      expect(find.text('Correction d\'écart'), findsOneWidget);
      expect(find.text('Resto midi'), findsOneWidget);

      await tester.tap(find.text('C\'est la même'));
      await tester.pumpAndSettle();
      expect(find.text('Resto midi'), findsNothing);

      await tester.tap(find.byKey(const Key('gap.filter.done')));
      await tester.pumpAndSettle();
      expect(find.text('Resto midi'), findsOneWidget);
    },
  );

  testWidgets('Correction d\'écart › Ajouter sur une manquante › l\'écart et '
      'la ligne Manquantes baissent', (tester) async {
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
    String textOf(String key) => tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data ?? '')
        .join(' ');
    expect(textOf('gap.gap'), contains('84,60'));
    expect(textOf('gap.part.missing'), contains('88,40'));
    expect(find.byKey(const Key('gap.row.b8')), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('gap.row.b8')),
        matching: find.textContaining('Ajouter ·'),
      ),
    );
    await tester.pumpAndSettle();

    expect(textOf('gap.gap'), contains('77,80'));
    expect(textOf('gap.part.missing'), contains('81,60'));
    expect(find.byKey(const Key('gap.row.b8')), findsNothing);
  });

  testWidgets('Correction d\'écart › Ajuster de −45,00 € puis Terminer › la '
      'carte Écart de solde est traitée', (tester) async {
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
    expect(find.text('45,00 € restent inexpliqués'), findsOneWidget);
    expect(find.byKey(const Key('gap.finish')), findsNothing);

    await tester.tap(find.byKey(const Key('gap.adjust')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('gap.adjust.confirm')));
    await tester.pumpAndSettle();
    expect(find.text('45,00 € restent inexpliqués'), findsNothing);

    for (final ref in ['b8', 'b9', 'b10']) {
      await tester.tap(
        find.descendant(
          of: find.byKey(Key('gap.row.$ref')),
          matching: find.textContaining('Ajouter ·'),
        ),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('gap.row.a5')),
        matching: find.text('Supprimer'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Supprimer'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('C\'est la même'));
    await tester.pumpAndSettle();

    expect(find.text('Écart expliqué'), findsOneWidget);
    await tester.tap(find.byKey(const Key('gap.finish')));
    await tester.pumpAndSettle();

    expect(find.text('Correction d\'écart'), findsNothing);
  });
}
