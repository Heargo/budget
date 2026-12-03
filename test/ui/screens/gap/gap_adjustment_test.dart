import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/gap_review_setup.dart';
import '../../../helpers/gap_screen_setup.dart';
import '../../../helpers/pump_app.dart';

// Literal amounts: U+2212 minus, U+00A0 before €.
const _unexplained = '45,00 € restent inexpliqués';
const _adjustLabel = 'Ajuster de −45,00 €';

Future<List<Transaction>> _entries(WidgetTester tester, GapHarness h) => tester
    .runAsync(
      () => h.container
          .read(transactionRepositoryProvider)
          .watchAll(accountId: gapAccount)
          .first,
    )
    .then((l) => l!);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await settleGap(tester);
}

void main() {
  group('Avant la période', () {
    testWidgets('the card shows the part before the period, the adjust '
        'button and Remonter d\'un mois', (tester) async {
      await pumpGapScreen(tester);

      expect(find.text(_unexplained), findsOneWidget);
      expect(find.text(_adjustLabel), findsOneWidget);
      expect(find.byKey(const Key('gap.adjust')), findsOneWidget);
      expect(find.text('Remonter d\'un mois'), findsNWidgets(2));
    });

    testWidgets('Remonter d\'un mois shows Decathlon as missing and the card '
        'disappears', (tester) async {
      await pumpGapScreen(tester);

      await _tap(tester, find.text('Remonter d\'un mois').last);

      expect(find.byKey(const Key('gap.row.b11')), findsOneWidget);
      expect(find.text(_unexplained), findsNothing);
      expect(find.byKey(const Key('gap.adjust')), findsNothing);
    });

    testWidgets('when the bank provides nothing older, Remonter d\'un mois '
        'is replaced by a message', (tester) async {
      final bank = BalancedBankSource(
        transactions: [
          for (final b in mockupBank)
            if (b.reference != 'b11') b,
        ],
        balances: {gapAccount: mockBankBalance},
      );
      await pumpGapScreen(tester, bank: bank);
      expect(
        find.text('La banque ne fournit pas d\'historique plus ancien'),
        findsNothing,
      );

      await tapKey(tester, 'gap.period.back');
      await tapKey(tester, 'gap.period.back');

      expect(
        find.text('La banque ne fournit pas d\'historique plus ancien'),
        findsOneWidget,
      );
      expect(find.text('Remonter d\'un mois'), findsOneWidget);
    });
  });

  group('Ajuster le solde', () {
    testWidgets('Ajuster de −45,00 € asks for a confirmation, Divers by '
        'default, and creates nothing before it', (tester) async {
      final h = await pumpGapScreen(tester);

      await tapKey(tester, 'gap.adjust');

      expect(find.byKey(const Key('gap.adjust.confirm')), findsOneWidget);
      expect(find.text('Divers'), findsWidgets);
      expect(
        (await _entries(
          tester,
          h,
        )).where((t) => t.source == TransactionSource.adjustment),
        isEmpty,
      );

      await _tap(tester, find.text('Annuler'));

      expect(find.byKey(const Key('gap.adjust.confirm')), findsNothing);
      expect(
        (await _entries(
          tester,
          h,
        )).where((t) => t.source == TransactionSource.adjustment),
        isEmpty,
      );
    });

    testWidgets('confirming creates the adjustment of today in Divers and '
        'the card disappears', (tester) async {
      final h = await pumpGapScreen(tester);

      await tapKey(tester, 'gap.adjust');
      await tapKey(tester, 'gap.adjust.confirm');

      final adjustment = (await _entries(
        tester,
        h,
      )).singleWhere((t) => t.source == TransactionSource.adjustment);
      expect(adjustment.amount, const Money(-4500));
      expect(adjustment.categoryId, 'cat-misc');
      expect(adjustment.label, 'Ajustement de solde');
      expect(adjustment.date, DateTime(2026, 11, 27));
      expect(
        await tester.runAsync(() => balanceOf(h.container, gapAccount)),
        const Money(210362),
      );
      expect(textOf(tester, 'gap.gap'), contains('39,60'));
      expect(find.text(_unexplained), findsNothing);
      expect(find.byKey(const Key('gap.adjust')), findsNothing);
    });

    testWidgets('the category can be changed in the dialog', (tester) async {
      final h = await pumpGapScreen(tester);

      await tapKey(tester, 'gap.adjust');
      await _tap(tester, find.text('Restaurants').last);
      await tapKey(tester, 'gap.adjust.confirm');

      final adjustment = (await _entries(
        tester,
        h,
      )).singleWhere((t) => t.source == TransactionSource.adjustment);
      expect(adjustment.categoryId, 'cat-restaurants');
    });

    testWidgets('a positive remainder adjusts by +55,00 € in Autre revenu', (
      tester,
    ) async {
      // A 100,00 expense before the period: the part before it is −55,00 €.
      final h = await pumpGapScreen(
        tester,
        extraEntries: [
          gapEntry('old', DateTime(2026, 10, 15), -10000, 'Ancienne'),
        ],
      );

      expect(find.text('Ajuster de +55,00 €'), findsOneWidget);
      await tapKey(tester, 'gap.adjust');
      expect(find.text('Autre revenu'), findsWidgets);
      await tapKey(tester, 'gap.adjust.confirm');

      final adjustment = (await _entries(
        tester,
        h,
      )).singleWhere((t) => t.source == TransactionSource.adjustment);
      expect(adjustment.amount, const Money(5500));
      expect(adjustment.categoryId, 'cat-other-income');
    });
  });

  group('Terminer', () {
    testWidgets('Terminer · écart expliqué appears once the gap is explained '
        'and brings back Régularisation with the card treated', (tester) async {
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final h = (await tester.runAsync(
        () => gapHarness(linked: [gapAccount]),
      ))!;
      await tester.runAsync(
        () => h.container.read(bankSyncRepositoryProvider).replaceOpenItems([
          const BalanceGapItem(
            accountId: gapAccount,
            bankBalance: mockBankBalance,
            appBalance: mockAppBalance,
          ),
        ]),
      );
      await pumpApp(
        tester,
        database: h.db,
        overrides: [bankSourceProvider.overrideWithValue(h.source)],
      );
      await settleGap(tester);
      await tester.tap(find.byTooltip('Synchro').last);
      await settleGap(tester);
      await tapKey(tester, 'sync.gap.$gapAccount.open');
      expect(find.byKey(const Key('gap.finish')), findsNothing);

      await tapKey(tester, 'gap.period.back');
      for (final ref in ['b8', 'b9', 'b10', 'b11']) {
        await _tap(tester, inRow(ref, find.textContaining('Ajouter ·')));
      }
      await _tap(tester, inRow('a5', find.text('Supprimer')));
      await _tap(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Supprimer'),
        ),
      );
      await _tap(tester, find.text('C\'est la même'));

      expect(textOf(tester, 'gap.status'), 'Écart expliqué');
      expect(find.byKey(const Key('gap.finish')), findsOneWidget);
      expect(find.text('Terminer · écart expliqué'), findsOneWidget);

      await tapKey(tester, 'gap.finish');

      expect(find.text('Correction d\'écart'), findsNothing);
      expect(
        find.text('Écart expliqué · 2 saisies en attente à la banque'),
        findsOneWidget,
      );
      final repo = h.container.read(transactionRepositoryProvider);
      for (final (id, ref) in [
        ('a4', 'b4'),
        ('a6', 'b5'),
        ('a7', 'b6'),
        ('a8', 'b7'),
      ]) {
        final entry = await tester.runAsync(() => repo.getById(id));
        expect(entry?.source, TransactionSource.matched, reason: id);
        expect(entry?.bankReference, ref, reason: id);
        expect(
          await tester.runAsync(() => bankStatus(h.db, ref)),
          'done',
          reason: ref,
        );
      }
    });
  });

  group('Badge Ajustement', () {
    testWidgets('Opérations and the home screen show the Ajustement badge', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = (await tester.runAsync(demoDatabase))!;
      final container = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      addTearDown(container.dispose);
      await tester.runAsync(
        () => container
            .read(transactionRepositoryProvider)
            .add(
              Transaction(
                id: 'adj',
                accountId: DemoData.currentAccountId,
                date: DateTime(2026, 11, 27),
                amount: const Money(-4500),
                categoryId: 'cat-misc',
                label: 'Ajustement de solde',
                source: TransactionSource.adjustment,
              ),
            ),
      );
      await pumpApp(tester, database: db);
      await settleGap(tester);

      expect(find.text('Ajustement'), findsOneWidget);

      await tapKey(tester, 'home.operations.all');

      expect(
        find.descendant(
          of: find.byKey(const Key('operations.row.adj')),
          matching: find.text('Ajustement'),
        ),
        findsOneWidget,
      );
    });
  });
}
