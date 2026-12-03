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

  testWidgets('Synchro › Corriger l\'écart › C\'est la même › la ligne est '
      'dans Pointées', (tester) async {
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

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync.gap.$gapAccount.open')));
    await tester.pumpAndSettle();
    expect(find.text('Correction d\'écart'), findsOneWidget);
    expect(find.text('Resto midi'), findsOneWidget);

    await tester.tap(find.text('C\'est la même'));
    await tester.pumpAndSettle();
    expect(find.text('Resto midi'), findsNothing);

    await tester.tap(find.byKey(const Key('gap.filter.done')));
    await tester.pumpAndSettle();
    expect(find.text('Resto midi'), findsOneWidget);
  });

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

    await tester.tap(find.byTooltip('Synchro').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sync.gap.$gapAccount.open')));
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
}
