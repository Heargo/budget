import 'package:budget/application/providers.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/gap_review_setup.dart';
import '../../../helpers/gap_screen_setup.dart';

const _groceriesRule = LearnedRule(
  pattern: 'CB BOULANGERIE*',
  categoryId: 'cat-groceries',
);

/// A 45,00 entry and the 54,00 bank transaction it matches, 21/11/2026.
final _fnacEntry = gapEntry('x1', DateTime(2026, 11, 21), -4500, 'Fnac');
final _fnacBank = gapBank('bx', DateTime(2026, 11, 21), -5400, 'CB FNAC PARIS');

/// Taps [target], waits for the toast the action raises and returns its
/// text, then lets the screen settle.
Future<String> _tapForToast(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (find.byKey(const Key('toast')).evaluate().isNotEmpty) break;
  }
  final text = textOf(tester, 'toast');
  await settleGap(tester);
  return text;
}

/// Keys of the row cards on screen, top to bottom.
List<String> _rowOrder(WidgetTester tester) {
  final rows = <(double, String)>[];
  for (final w in tester.widgetList(
    find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('gap.row.'),
    ),
  )) {
    final key = (w.key! as ValueKey<String>).value;
    rows.add((tester.getTopLeft(find.byKey(Key(key))).dy, key.substring(8)));
  }
  rows.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final r in rows) r.$2];
}

Future<Transaction?> _entry(WidgetTester tester, GapHarness h, String id) =>
    tester
        .runAsync(
          () => h.container.read(transactionRepositoryProvider).getById(id),
        )
        .then((t) => t);

void main() {
  group('Ajouter', () {
    testWidgets('Ajouter · Courses creates the bank entry and points it', (
      tester,
    ) async {
      final h = await pumpGapScreen(tester, rules: const [_groceriesRule]);

      final toast = await _tapForToast(
        tester,
        inRow('b8', find.text('Ajouter · Courses')),
      );

      expect(toast, contains('ajoutée dans Courses et pointée'));
      expect(toast.toLowerCase(), contains('boulangerie marie'));
      final entries = (await tester.runAsync(
        () => h.container
            .read(transactionRepositoryProvider)
            .watchAll(accountId: gapAccount)
            .first,
      ))!;
      final added = entries.singleWhere((t) => t.bankReference == 'b8');
      expect(added.source, TransactionSource.bank);
      expect(added.amount, const Money(-680));
      expect(added.categoryId, 'cat-groceries');
      expect(await tester.runAsync(() => bankStatus(h.db, 'b8')), 'done');
      expect(textOf(tester, 'gap.gap'), contains('77,80'));
      expect(textOf(tester, 'gap.part.missing'), contains('81,60'));
      expect(find.byKey(const Key('gap.row.b8')), findsNothing);
      await tapKey(tester, 'gap.filter.done');
      expect(find.byKey(const Key('gap.row.b8')), findsOneWidget);
    });

    testWidgets('without a learned rule the proposal is Divers', (
      tester,
    ) async {
      await pumpGapScreen(tester);

      expect(inRow('b9', find.text('Ajouter · Divers')), findsOneWidget);
      expect(inRow('b8', find.text('Ajouter · Divers')), findsOneWidget);
    });

    testWidgets('a long press on Ajouter changes the category', (tester) async {
      final h = await pumpGapScreen(tester, rules: const [_groceriesRule]);

      await tester.longPress(inRow('b8', find.text('Ajouter · Courses')));
      await settleGap(tester);
      await tester.tap(find.text('Restaurants').last);
      await settleGap(tester);

      expect(inRow('b8', find.text('Ajouter · Restaurants')), findsOneWidget);
      await _tapForToast(
        tester,
        inRow('b8', find.text('Ajouter · Restaurants')),
      );
      final entries = (await tester.runAsync(
        () => h.container
            .read(transactionRepositoryProvider)
            .watchAll(accountId: gapAccount)
            .first,
      ))!;
      expect(
        entries.singleWhere((t) => t.bankReference == 'b8').categoryId,
        'cat-restaurants',
      );
    });
  });

  group('Associer…', () {
    testWidgets('on a missing line, candidates are sorted by amount gap', (
      tester,
    ) async {
      await pumpGapScreen(tester);

      await tapKey(tester, 'gap.filter.todo');
      await tester.tap(inRow('b8', find.text('Associer…')));
      await settleGap(tester);

      expect(
        find.text('Associer cette transaction à une saisie'),
        findsOneWidget,
      );
      // b8 is 6,80: Kebab 9,50, Cinéma 12,00, Resto midi 14,50, Pharmacie
      // 18,90, Courses Lidl 27,30, Amazon 34,99: the six closest in amount.
      expect(_rowOrder(tester), ['b8', 'a5', 'a10', 'a8', 'a6', 'a9', 'a4']);
      expect(find.text('Associer ici'), findsNWidgets(6));
    });

    testWidgets('Amazon comes first at ±3 days, 4 days apart, and Associer '
        'ici points the pair', (tester) async {
      final h = await pumpGapScreen(tester);
      await tapKey(tester, 'gap.tolerance.3');

      await tester.ensureVisible(inRow('b4', find.text('Associer…')));
      await tester.tap(inRow('b4', find.text('Associer…')));
      await settleGap(tester);

      expect(_rowOrder(tester).take(2), ['b4', 'a4']);
      expect(
        inRow('a4', find.textContaining('Même montant · 4 j de décalage')),
        findsOneWidget,
      );

      await _tapForToast(tester, inRow('a4', find.text('Associer ici')));

      final amazon = await _entry(tester, h, 'a4');
      expect(amazon?.source, TransactionSource.matched);
      expect(amazon?.bankReference, 'b4');
      expect(amazon?.amount, const Money(-3499));
      expect(await tester.runAsync(() => bankStatus(h.db, 'b4')), 'done');
      expect(textOf(tester, 'gap.gap'), contains('84,60'));
      await tapKey(tester, 'gap.filter.done');
      expect(find.text('Amazon'), findsOneWidget);
      expect(find.textContaining('AMAZON'), findsOneWidget);
    });

    testWidgets('on an absent line, a 54,00 transaction for a 45,00 entry '
        'shows the 9,00 gap and the entry takes the bank amount', (
      tester,
    ) async {
      final h = await pumpGapScreen(
        tester,
        extraEntries: [_fnacEntry],
        extraBank: [_fnacBank],
      );

      await tester.ensureVisible(inRow('x1', find.text('Associer…')));
      await tester.tap(inRow('x1', find.text('Associer…')));
      await settleGap(tester);

      expect(
        find.text('Associer cette saisie à une transaction'),
        findsOneWidget,
      );
      expect(_rowOrder(tester).take(2), ['x1', 'bx']);
      expect(
        inRow('bx', find.textContaining('Écart de 9,00 €')),
        findsOneWidget,
      );
      expect(
        inRow(
          'bx',
          find.textContaining('la saisie prendra le montant de la banque'),
        ),
        findsOneWidget,
      );

      final toast = await _tapForToast(
        tester,
        inRow('bx', find.text('Associer ici')),
      );

      expect(toast, contains('Montant corrigé à'));
      expect(toast, contains('54,00 €'));
      final fnac = await _entry(tester, h, 'x1');
      expect(fnac?.amount, const Money(-5400));
      expect(fnac?.source, TransactionSource.matched);
      expect(fnac?.bankReference, 'bx');
      expect(fnac?.date, DateTime(2026, 11, 21));
      expect(await tester.runAsync(() => bankStatus(h.db, 'bx')), 'done');
    });

    testWidgets('a pending line offers only Associer…', (tester) async {
      await pumpGapScreen(tester);
      await tapKey(tester, 'gap.filter.pending');

      expect(inRow('a9', find.text('Associer…')), findsOneWidget);
      expect(inRow('a9', find.text('Autre compte')), findsNothing);
      expect(inRow('a9', find.text('Supprimer')), findsNothing);

      await tester.tap(inRow('a9', find.text('Associer…')));
      await settleGap(tester);

      expect(_rowOrder(tester).first, 'a9');
      expect(find.text('Associer ici'), findsWidgets);
    });

    testWidgets('selection hides the filters; Annuler brings the list and '
        'the filters back', (tester) async {
      await pumpGapScreen(tester);
      await tester.tap(inRow('b8', find.text('Associer…')));
      await settleGap(tester);

      expect(find.byKey(const Key('gap.pick.cancel')), findsOneWidget);
      for (final f in ['todo', 'pending', 'done']) {
        expect(find.byKey(Key('gap.filter.$f')), findsNothing);
      }

      await tapKey(tester, 'gap.pick.cancel');

      expect(find.byKey(const Key('gap.pick.cancel')), findsNothing);
      for (final f in ['todo', 'pending', 'done']) {
        expect(find.byKey(Key('gap.filter.$f')), findsOneWidget);
      }
      expect(find.text('Associer ici'), findsNothing);
      expect(find.byKey(const Key('gap.row.b8')), findsOneWidget);
      expect(textOf(tester, 'gap.gap'), contains('84,60'));
    });
  });

  group('Autre compte', () {
    testWidgets('Kebab moves to the Compte joint: the joint balance drops '
        'by 9,50, the gap rises to 94,10', (tester) async {
      final h = await pumpGapScreen(tester);
      final jointBefore = (await tester.runAsync(
        () => balanceOf(h.container, DemoData.jointAccountId),
      ))!;

      await tester.tap(inRow('a5', find.text('Autre compte')));
      await settleGap(tester);
      await tester.tap(find.text('Compte joint'));
      await settleGap(tester);

      expect(find.byKey(const Key('gap.row.a5')), findsNothing);
      expect(textOf(tester, 'gap.gap'), contains('94,10'));
      expect(find.byKey(const Key('gap.part.absent')), findsNothing);
      final moved = await _entry(tester, h, 'a5');
      expect(moved?.accountId, DemoData.jointAccountId);
      final jointAfter = (await tester.runAsync(
        () => balanceOf(h.container, DemoData.jointAccountId),
      ))!;
      expect(jointAfter, Money(jointBefore.cents - 950));
    });
  });

  group('Supprimer', () {
    testWidgets('asks for confirmation; Annuler changes nothing', (
      tester,
    ) async {
      final h = await pumpGapScreen(tester);

      await tester.tap(inRow('a5', find.text('Supprimer')));
      await settleGap(tester);
      expect(find.text('Supprimer cette opération ?'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      await settleGap(tester);

      expect(find.text('Supprimer cette opération ?'), findsNothing);
      expect(find.byKey(const Key('gap.row.a5')), findsOneWidget);
      expect(textOf(tester, 'gap.gap'), contains('84,60'));
      expect(await _entry(tester, h, 'a5'), isNotNull);
    });

    testWidgets('confirming deletes the entry and the gap rises to 94,10', (
      tester,
    ) async {
      final h = await pumpGapScreen(tester);

      await tester.tap(inRow('a5', find.text('Supprimer')));
      await settleGap(tester);
      final toast = await _tapForToast(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Supprimer'),
        ),
      );

      expect(toast, contains('supprimée'));
      expect(await _entry(tester, h, 'a5'), isNull);
      expect(find.byKey(const Key('gap.row.a5')), findsNothing);
      expect(textOf(tester, 'gap.gap'), contains('94,10'));
    });
  });
}
