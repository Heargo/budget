import 'package:budget/application/providers.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/gap_review_setup.dart';
import '../../../helpers/gap_screen_setup.dart';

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

Future<Transaction?> _entry(WidgetTester tester, GapHarness h, String id) =>
    tester
        .runAsync(
          () => h.container.read(transactionRepositoryProvider).getById(id),
        )
        .then((t) => t);

Future<void> _pickBank(WidgetTester tester, String ref) async {
  final button = inRow(ref, find.text('Associer…'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await settleGap(tester);
}

void main() {
  group('Associer… sur une transaction manquante', () {
    testWidgets('shows the six closest entries, the banner and a button '
        'for the others', (tester) async {
      await pumpGapScreen(tester);

      await _pickBank(tester, 'b8');

      expect(
        find.text(
          'Toutes les opérations du compte, les plus proches en montant puis '
          'en date d\'abord. Une opération déjà liée perd son lien.',
        ),
        findsOneWidget,
      );
      expect(_rowOrder(tester), ['b8', 'a5', 'a10', 'a8', 'a6', 'a9', 'a4']);
      expect(find.text('Voir 7 autres opérations'), findsOneWidget);

      await tester.ensureVisible(find.text('Voir 7 autres opérations'));
      await tester.tap(find.text('Voir 7 autres opérations'));
      await settleGap(tester);

      expect(_rowOrder(tester), hasLength(14));
      expect(find.text('Voir 7 autres opérations'), findsNothing);
      expect(find.byKey(const Key('gap.row.e-before')), findsOneWidget);
    });

    testWidgets('a linked candidate says what it is linked to and has a '
        'secondary button, a free one a primary button', (tester) async {
      await pumpGapScreen(tester);
      await _pickBank(tester, 'b8');

      expect(inRow('a8', find.text('Déjà liée')), findsOneWidget);
      expect(
        inRow(
          'a8',
          find.textContaining('Liée à CB SUMUP *CHEZ PAUL du 21 nov.'),
        ),
        findsOneWidget,
      );
      expect(
        inRow('a8', find.textContaining('ce lien sera défait')),
        findsOneWidget,
      );
      expect(
        inRow(
          'a8',
          find.textContaining('la transaction redeviendra manquante'),
        ),
        findsOneWidget,
      );
      expect(
        inRow('a8', find.widgetWithText(OutlinedButton, 'Associer ici')),
        findsOneWidget,
      );
      expect(
        inRow('a8', find.widgetWithText(FilledButton, 'Associer ici')),
        findsNothing,
      );

      expect(inRow('a5', find.text('Déjà liée')), findsNothing);
      expect(
        inRow('a5', find.widgetWithText(FilledButton, 'Associer ici')),
        findsOneWidget,
      );
    });

    testWidgets('an entry before the period is marked Hors période', (
      tester,
    ) async {
      await pumpGapScreen(tester);
      await _pickBank(tester, 'b8');
      await tester.ensureVisible(find.text('Voir 7 autres opérations'));
      await tester.tap(find.text('Voir 7 autres opérations'));
      await settleGap(tester);

      expect(inRow('e-before', find.text('Hors période')), findsOneWidget);
      expect(inRow('e-before', find.text('Déjà liée')), findsNothing);
    });

    testWidgets('Associer ici on a linked entry undoes its link and says '
        'so in the toast', (tester) async {
      final h = await pumpGapScreen(tester);
      await _pickBank(tester, 'b8');

      final toast = await _tapForToast(
        tester,
        inRow('a8', find.text('Associer ici')),
      );

      expect(toast, contains('pointée'));
      expect(toast, contains('· ancien lien défait'));
      final a8 = await _entry(tester, h, 'a8');
      expect(a8?.bankReference, 'b8');
      expect(a8?.source, TransactionSource.matched);
      // The old transaction, b7, is missing again.
      await tapKey(tester, 'gap.filter.todo');
      expect(find.byKey(const Key('gap.row.b7')), findsOneWidget);
    });

    testWidgets('Associer ici on a free entry has no undo mention', (
      tester,
    ) async {
      await pumpGapScreen(tester);
      await _pickBank(tester, 'b8');
      expect(find.text('Voir 7 autres opérations'), findsOneWidget);

      final toast = await _tapForToast(
        tester,
        inRow('a5', find.text('Associer ici')),
      );

      expect(toast, isNot(contains('ancien lien défait')));
    });
  });

  group('Associer… sur une saisie absente', () {
    testWidgets('a paired bank transaction is offered; associating undoes '
        'the old pair', (tester) async {
      final h = await pumpGapScreen(tester);
      await tapKey(tester, 'gap.filter.todo');
      final button = inRow('a5', find.text('Associer…'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await settleGap(tester);

      expect(inRow('b4', find.text('Déjà liée')), findsOneWidget);
      expect(inRow('b4', find.textContaining('du 11 nov.')), findsOneWidget);
      expect(
        inRow('b4', find.textContaining('la saisie redeviendra absente')),
        findsOneWidget,
      );

      final toast = await _tapForToast(
        tester,
        inRow('b4', find.text('Associer ici')),
      );

      expect(toast, contains('· ancien lien défait'));
      final a5 = await _entry(tester, h, 'a5');
      expect(a5?.bankReference, 'b4');
      await tapKey(tester, 'gap.filter.todo');
      expect(find.byKey(const Key('gap.row.a4')), findsOneWidget);
    });
  });

  group('Pointées › Associer à une autre…', () {
    testWidgets('every line of Pointées offers it and opens the selection '
        'on its entry', (tester) async {
      await pumpGapScreen(tester);
      await tapKey(tester, 'gap.filter.done');

      for (final ref in ['b1', 'b4']) {
        expect(
          inRow(ref, find.text('Associer à une autre…')),
          findsOneWidget,
          reason: ref,
        );
      }

      final button = inRow('b4', find.text('Associer à une autre…'));
      await tester.ensureVisible(button);
      await tester.tap(button);
      await settleGap(tester);

      expect(
        find.text('Associer cette saisie à une transaction'),
        findsOneWidget,
      );
      expect(find.text('Associer ici'), findsWidgets);
    });
  });
}
