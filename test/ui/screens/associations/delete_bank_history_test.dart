import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_bank_sync_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';

// Literal amounts: U+00A0 precedes the euro sign, U+2212 is the minus.

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

Future<AppDatabase> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await pumpApp(tester);
  await tester.tap(find.byTooltip('Synchro').last);
  await _settle(tester);
  await tester.tap(find.byKey(const Key('sync.associations')));
  await _settle(tester);
  return db;
}

Future<void> _openRow(WidgetTester tester, String reference) async {
  final row = find.byKey(Key('associations.row.$reference'));
  await tester.scrollUntilVisible(
    row,
    200,
    scrollable: find
        .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical)
        .first,
  );
  await tester.tap(row);
  await _settle(tester);
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await _settle(tester);
}

Future<List<String>> _stored(WidgetTester tester, AppDatabase db) async =>
    (await tester.runAsync(
      () async => [
        for (final r in await db.select(db.bankTransactions).get()) r.reference,
      ],
    ))!;

const _deleteKey = Key('associations.drawer.delete');
const _purgeKey = Key('associations.purge');
const _confirmKey = Key('associations.purge.confirm');
final _drawer = find.byKey(const Key('associations.drawer'));

void main() {
  group('Drawer : Supprimer de l\'historique', () {
    testWidgets('bouton rouge sous la note Automatique', (tester) async {
      await _open(tester);
      await _openRow(tester, 'demo-k2');

      final button = find.byKey(_deleteKey);
      expect(button, findsOneWidget);
      expect(
        find.descendant(
          of: button,
          matching: find.text("Supprimer de l'historique"),
        ),
        findsOneWidget,
      );
      final note = find.textContaining('Automatique : même montant');
      expect(
        tester.getTopLeft(button).dy,
        greaterThan(tester.getTopLeft(note).dy),
      );
    });

    testWidgets('avertissement : ligne de la transaction et message', (
      tester,
    ) async {
      await _open(tester);
      await _openRow(tester, 'demo-k2');
      await _tap(tester, find.byKey(_deleteKey));

      expect(find.text('Historique de la banque'), findsOneWidget);
      expect(find.text("Supprimer de l'historique ?"), findsOneWidget);
      expect(find.text('PAYPAL *SPOTIFY 35314'), findsWidgets);
      expect(find.text("Aujourd'hui · Courant"), findsOneWidget);
      expect(find.text('−10,99\u00a0€'), findsWidgets);
      expect(
        find.text(
          "La transaction disparaît de l'historique de l'app, pas de la "
          'banque. Une prochaine synchro peut la remettre si la banque la '
          'renvoie encore.',
        ),
        findsOneWidget,
      );
      expect(find.text('Annuler'), findsOneWidget);
      expect(find.text('Supprimer'), findsOneWidget);
    });

    testWidgets('Annuler de l\'avertissement ne supprime rien', (tester) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k2');
      await _tap(tester, find.byKey(_deleteKey));

      await _tap(tester, find.text('Annuler'));

      expect(find.text("Supprimer de l'historique ?"), findsNothing);
      expect(await _stored(tester, db), contains('demo-k2'));
      expect(find.text("Transaction supprimée de l'historique"), findsNothing);
    });

    testWidgets('Supprimer : ligne retirée, drawer fermé, toast', (
      tester,
    ) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k2');
      await _tap(tester, find.byKey(_deleteKey));

      await _tap(tester, find.text('Supprimer'));

      expect(_drawer, findsNothing);
      expect(find.text("Supprimer de l'historique ?"), findsNothing);
      expect(
        find.text("Transaction supprimée de l'historique"),
        findsOneWidget,
      );
      expect(await _stored(tester, db), isNot(contains('demo-k2')));
      expect(find.byKey(const Key('associations.row.demo-k2')), findsNothing);
    });

    testWidgets('liée : le message cite l\'opération, déliée, Annuler remet '
        'tout', (tester) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k3');
      await _tap(tester, find.byKey(_deleteKey));
      expect(
        find.text(
          "La transaction disparaît de l'historique de l'app, pas de la "
          'banque. « Carrefour City » est conservée et déliée. Une prochaine '
          'synchro peut la remettre si la banque la renvoie encore.',
        ),
        findsOneWidget,
      );

      await _tap(tester, find.text('Supprimer'));

      final repo = DriftTransactionRepository(db);
      final freed = (await tester.runAsync(() => repo.getById('tx-09')))!;
      expect(freed.bankReference, isNull);
      expect(freed.source, TransactionSource.manual);

      await tester.tap(find.text('Annuler'));
      await _settle(tester);

      final back = (await tester.runAsync(() => repo.getById('tx-09')))!;
      expect(back.bankReference, 'demo-k3');
      expect(back.source, TransactionSource.matched);
      expect(await _stored(tester, db), contains('demo-k3'));
      final status = await tester.runAsync(
        () => DriftBankSyncRepository(db).find('demo-k3'),
      );
      expect(status, isNotNull);
    });
  });

  group('Feuille Supprimer l\'historique sur une période', () {
    testWidgets('corbeille dans l\'en-tête, feuille, aperçu par défaut', (
      tester,
    ) async {
      await _open(tester);
      expect(
        find.byTooltip("Supprimer l'historique sur une période"),
        findsOneWidget,
      );

      await _tap(tester, find.byKey(_purgeKey));

      expect(find.text("Supprimer l'historique"), findsOneWidget);
      expect(
        find.text(
          "Transactions bancaires conservées dans l'app · tous les comptes",
        ),
        findsOneWidget,
      );
      expect(find.text('Du'), findsOneWidget);
      expect(find.text('Au'), findsOneWidget);
      expect(find.text('21 transactions bancaires'), findsOneWidget);
      expect(find.text('15 liées · 6 non saisies'), findsOneWidget);
      expect(
        find.text(
          "Les opérations de l'app ne sont jamais supprimées : celles liées "
          'à ces transactions sont seulement déliées.',
        ),
        findsOneWidget,
      );
      expect(find.text('Supprimer 21 transactions'), findsOneWidget);
    });

    testWidgets('filtre de compte : compte dans le sous-titre et l\'aperçu', (
      tester,
    ) async {
      await _open(tester);
      await _tap(tester, find.text('Joint'));

      await _tap(tester, find.byKey(_purgeKey));

      expect(
        find.text(
          "Transactions bancaires conservées dans l'app · Compte joint",
        ),
        findsOneWidget,
      );
      expect(find.text('5 transactions bancaires'), findsOneWidget);
      expect(find.text('4 liées · 1 non saisie'), findsOneWidget);
      expect(find.text('Supprimer 5 transactions'), findsOneWidget);
    });

    testWidgets('avertissement : message avec les opérations liées, Annuler '
        'ne supprime rien', (tester) async {
      final db = await _open(tester);
      await _tap(tester, find.byKey(_purgeKey));
      await _tap(tester, find.byKey(_confirmKey));

      expect(find.text('Historique de la banque'), findsOneWidget);
      expect(
        find.text('Supprimer 21 transactions bancaires ?'),
        findsOneWidget,
      );
      expect(find.textContaining('Du 1 nov. au '), findsOneWidget);
      expect(
        find.textContaining(
          " · tous les comptes. Elles disparaissent de l'historique de l'app, "
          'pas de la banque ; 15 opérations liées sont conservées et déliées. '
          'Une prochaine synchro peut remettre celles que la banque renvoie '
          'encore.',
        ),
        findsOneWidget,
      );

      await _tap(tester, find.text('Annuler'));

      expect(find.text('Supprimer 21 transactions bancaires ?'), findsNothing);
      expect((await _stored(tester, db)).length, 22);
    });

    testWidgets('Supprimer : lignes retirées, feuille fermée, toast, Annuler '
        'remet tout', (tester) async {
      final db = await _open(tester);
      await _tap(tester, find.byKey(_purgeKey));
      await _tap(tester, find.byKey(_confirmKey));

      await _tap(tester, find.text('Supprimer'));

      expect(find.byKey(_confirmKey), findsNothing);
      expect(
        find.text('21 transactions supprimées de l\'historique'),
        findsOneWidget,
      );
      // Only the 30 Oct line (outside the period) remains.
      expect(await _stored(tester, db), ['demo-k15']);
      final repo = DriftTransactionRepository(db);
      final freed = (await tester.runAsync(() => repo.getById('tx-09')))!;
      expect(freed.bankReference, isNull);

      await tester.tap(find.text('Annuler'));
      await _settle(tester);

      expect((await _stored(tester, db)).length, 22);
      final back = (await tester.runAsync(() => repo.getById('tx-09')))!;
      expect(back.bankReference, 'demo-k3');
    });

    testWidgets('sans transaction : message vide et bouton inactif', (
      tester,
    ) async {
      final db = await _open(tester);
      await tester.runAsync(() => db.delete(db.bankTransactions).go());
      await _settle(tester);

      await _tap(tester, find.byKey(_purgeKey));

      expect(find.text('Aucune transaction sur cette période'), findsOneWidget);
      expect(find.text('Changez les dates ou le compte'), findsOneWidget);
      await tester.tap(find.byKey(_confirmKey));
      await _settle(tester);
      expect(find.textContaining('Supprimer 0'), findsNothing);
      expect(find.text('Historique de la banque'), findsNothing);
    });
  });
}
