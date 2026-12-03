import 'dart:async';

import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/gap_review_setup.dart';
import '../../../helpers/gap_screen_setup.dart';

// Amounts as French literals: U+202F thousands separator, U+00A0 before €.
const _appBalance = '2 148,62 €';
const _bankBalance = '2 064,02 €';

/// A bank that answers only once [gate] completes.
class _SlowBank extends BalancedBankSource {
  _SlowBank(this.gate) : super(balances: {gapAccount: mockBankBalance});

  final Completer<void> gate;

  @override
  Future<List<BankTransaction>> fetchTransactions(
    String accountId,
    DateTime from,
    DateTime to,
  ) async {
    await gate.future;
    return super.fetchTransactions(accountId, from, to);
  }
}

void main() {
  group('summary card', () {
    testWidgets('shows both balances, the gap and the four parts', (
      tester,
    ) async {
      await pumpGapScreen(tester);

      expect(find.text('Correction d\'écart'), findsOneWidget);
      expect(find.textContaining('Compte courant'), findsWidgets);
      expect(find.text('Solde app'), findsOneWidget);
      expect(find.text(_appBalance), findsOneWidget);
      expect(find.text('Solde banque'), findsOneWidget);
      expect(find.text(_bankBalance), findsOneWidget);
      expect(textOf(tester, 'gap.gap'), contains('84,60'));
      expect(textOf(tester, 'gap.status'), contains('5 points à traiter'));

      expect(textOf(tester, 'gap.part.missing'), contains('88,40'));
      expect(textOf(tester, 'gap.part.absent'), contains('9,50'));
      expect(textOf(tester, 'gap.part.pending'), contains('39,30'));
      expect(textOf(tester, 'gap.part.before'), contains('45,00'));
      expect(find.textContaining('1er nov.'), findsOneWidget);
    });
  });

  group('filters and list', () {
    testWidgets('À traiter lists the five lines to handle, with counters', (
      tester,
    ) async {
      await pumpGapScreen(tester);

      expect(
        textOf(tester, 'gap.filter.todo'),
        allOf(contains('À traiter'), contains('5')),
      );
      expect(
        textOf(tester, 'gap.filter.pending'),
        allOf(contains('En attente'), contains('2')),
      );
      expect(
        textOf(tester, 'gap.filter.done'),
        allOf(contains('Pointées'), contains('6')),
      );

      // Resto midi pair to confirm, one day apart.
      expect(find.text('Resto midi'), findsOneWidget);
      expect(find.textContaining('SUMUP'), findsOneWidget);
      expect(find.text('banque +1 j'), findsOneWidget);
      expect(find.text('C\'est la même'), findsOneWidget);
      expect(find.text('Pas la même'), findsOneWidget);
      // Missing in the app.
      expect(find.textContaining('BOULANGERIE'), findsOneWidget);
      expect(find.textContaining('TOTAL ACCESS'), findsOneWidget);
      expect(find.textContaining('PICARD'), findsOneWidget);
      expect(find.text('ignorée à la synchro'), findsOneWidget);
      // Absent from the bank.
      expect(find.text('Kebab'), findsOneWidget);
      // Not here.
      expect(find.text('Courses Lidl'), findsNothing);
      expect(find.text('Cinéma'), findsNothing);
      expect(find.text('Carrefour'), findsNothing);
    });

    testWidgets('En attente lists Courses Lidl and Cinéma', (tester) async {
      await pumpGapScreen(tester);

      await tapKey(tester, 'gap.filter.pending');

      expect(find.text('Courses Lidl'), findsOneWidget);
      expect(find.text('Cinéma'), findsOneWidget);
      expect(find.text('Kebab'), findsNothing);
    });

    testWidgets('Pointées lists the pairs already pointed', (tester) async {
      await pumpGapScreen(tester);

      await tapKey(tester, 'gap.filter.done');

      for (final label in [
        'Salaire',
        'Loyer',
        'Navigo',
        'Amazon',
        'Pharmacie',
        'Carrefour',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('Kebab'), findsNothing);
    });

    testWidgets('an empty filter shows its empty state', (tester) async {
      await pumpGapScreen(tester, deleteEntries: ['a9', 'a10']);

      await tapKey(tester, 'gap.filter.pending');

      expect(find.byKey(const Key('gap.empty')), findsOneWidget);
      expect(find.text('Courses Lidl'), findsNothing);
    });
  });

  group('tolerance', () {
    testWidgets('±3 days: Amazon is missing and absent, 4 days apart', (
      tester,
    ) async {
      await pumpGapScreen(tester);

      await tapKey(tester, 'gap.tolerance.3');

      expect(find.text('Amazon'), findsOneWidget);
      expect(find.textContaining('AMAZON'), findsOneWidget);
      expect(find.textContaining('même montant existe à 4 j'), findsWidgets);
      expect(textOf(tester, 'gap.filter.todo'), contains('7'));
    });

    testWidgets('±7 days: Amazon is pointed', (tester) async {
      await pumpGapScreen(tester);

      await tapKey(tester, 'gap.tolerance.3');
      await tapKey(tester, 'gap.tolerance.7');

      expect(find.textContaining('même montant existe'), findsNothing);
      await tapKey(tester, 'gap.filter.done');
      expect(find.text('Amazon'), findsOneWidget);
      expect(find.textContaining('AMAZON'), findsOneWidget);
    });
  });

  group('actions', () {
    testWidgets('C\'est la même moves Resto midi to Pointées', (tester) async {
      await pumpGapScreen(tester);

      await tester.tap(find.text('C\'est la même'));
      await settleGap(tester);

      expect(textOf(tester, 'gap.filter.todo'), contains('4'));
      expect(textOf(tester, 'gap.filter.done'), contains('7'));
      expect(find.text('Resto midi'), findsNothing);
      await tapKey(tester, 'gap.filter.done');
      expect(find.text('Resto midi'), findsOneWidget);
      expect(find.textContaining('SUMUP'), findsOneWidget);
    });

    testWidgets('Pas la même sends the pair back as two separate lines', (
      tester,
    ) async {
      await pumpGapScreen(tester);

      await tester.tap(find.text('Pas la même'));
      await settleGap(tester);

      expect(find.text('Pas la même'), findsNothing);
      expect(textOf(tester, 'gap.filter.todo'), contains('6'));
      expect(find.text('Resto midi'), findsOneWidget);
      expect(find.textContaining('SUMUP'), findsOneWidget);
    });

    testWidgets('Délier gives both lines of a pointed pair back to À traiter', (
      tester,
    ) async {
      await pumpGapScreen(tester);
      await tapKey(tester, 'gap.filter.done');

      await tester.tap(inRow('b6', find.text('Délier')));
      await settleGap(tester);

      expect(textOf(tester, 'gap.filter.todo'), contains('7'));
      expect(textOf(tester, 'gap.filter.done'), contains('5'));
      await tapKey(tester, 'gap.filter.todo');
      expect(find.text('Carrefour'), findsOneWidget);
      expect(find.textContaining('CARREFOUR'), findsOneWidget);
    });

    testWidgets('Tout confirmer links every pair to confirm', (tester) async {
      await pumpGapScreen(
        tester,
        extraEntries: [gapEntry('x1', DateTime(2026, 11, 24), -2000, 'Fnac')],
        extraBank: [
          gapBank('bx', DateTime(2026, 11, 24), -2000, 'CB MAGASIN 7781'),
        ],
      );
      expect(find.text('C\'est la même'), findsNWidgets(2));
      expect(textOf(tester, 'gap.filter.todo'), contains('6'));

      await tester.tap(find.text('Tout confirmer'));
      await settleGap(tester);

      expect(find.text('C\'est la même'), findsNothing);
      expect(textOf(tester, 'gap.filter.todo'), contains('4'));
      expect(textOf(tester, 'gap.filter.done'), contains('8'));
    });
  });

  group('states', () {
    testWidgets('shows a progress indicator while the bank answers', (
      tester,
    ) async {
      final gate = Completer<void>();
      await pumpGapScreen(tester, bank: _SlowBank(gate), settle: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Solde app'), findsNothing);

      gate.complete();
      await settleGap(tester);
      expect(find.text('Solde app'), findsOneWidget);
    });

    testWidgets('an expired bank access shows a message and Renouveler '
        'l\'accès', (tester) async {
      await pumpGapScreen(tester, expired: true);

      expect(find.text('Renouveler l\'accès'), findsOneWidget);
      expect(find.text('Solde app'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}
