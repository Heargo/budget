import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_bank_sync_repository.dart';
import 'package:budget/data/repositories/drift_transaction_repository.dart';
import 'package:budget/domain/model/transaction.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/domain/reconciliation/reconciliation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_links_setup.dart';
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

/// The demo app on the Associations screen.
Future<AppDatabase> _open(
  WidgetTester tester, {
  AppDatabase? database,
  double height = 3000,
}) async {
  tester.view.physicalSize = Size(800, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = await pumpApp(tester, database: database);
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

final _drawer = find.byKey(const Key('associations.drawer'));

Finder _inDrawer(String text) =>
    find.descendant(of: _drawer, matching: find.text(text));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.tap(f);
  await _settle(tester);
}

Future<Transaction> _entry(
  WidgetTester tester,
  AppDatabase db,
  String id,
) async =>
    (await tester.runAsync(() => DriftTransactionRepository(db).getById(id)))!;

Future<void> _toastUndo(WidgetTester tester) async {
  await tester.tap(find.text('Annuler'));
  await _settle(tester);
}

/// The demo where Spotify (tx-16) already carries the stored bank
/// transaction `old-k`, of the same amount.
Future<AppDatabase> _spotifyLinkedElsewhere() async {
  final db = await demoDatabase();
  final sync = DriftBankSyncRepository(db);
  final old = BankTransaction(
    reference: 'old-k',
    accountId: 'acc-current',
    bookingDate: DateTime(2026, 11, 25),
    amount: const Money(-1099),
    rawLabel: 'OLD SPOTIFY',
  );
  await sync.importNew([old]);
  await sync.settle(old);
  final repo = DriftTransactionRepository(db);
  final e = (await repo.getById('tx-16'))!;
  await repo.update(
    Transaction(
      id: e.id,
      accountId: e.accountId,
      date: e.date,
      amount: e.amount,
      categoryId: e.categoryId,
      label: e.label,
      source: TransactionSource.matched,
      bankReference: 'old-k',
    ),
  );
  return db;
}

void main() {
  group('Drawer : vue options', () {
    testWidgets('transaction non liée : bloc BANQUE, trois options, note', (
      tester,
    ) async {
      await _open(tester);
      await _openRow(tester, 'demo-k2');

      expect(_drawer, findsOneWidget);
      expect(_inDrawer('Transaction bancaire'), findsOneWidget);
      expect(_inDrawer('BANQUE'), findsOneWidget);
      expect(_inDrawer('PAYPAL *SPOTIFY 35314'), findsOneWidget);
      expect(
        _inDrawer("Aujourd'hui · Compte courant · Réf. demo-k2"),
        findsOneWidget,
      );
      expect(_inDrawer('−10,99 €'), findsOneWidget);
      expect(_inDrawer('LIÉE'), findsNothing);
      expect(_inDrawer('Délier'), findsNothing);

      final auto = tester.getTopLeft(_inDrawer('Lier automatiquement')).dy;
      final choose = tester.getTopLeft(_inDrawer('Choisir une opération')).dy;
      final add = tester
          .getTopLeft(_inDrawer('Ajouter comme nouvelle opération'))
          .dy;
      expect(auto, lessThan(choose));
      expect(choose, lessThan(add));
      expect(
        _inDrawer("Toutes les opérations de l'app, même celles déjà liées"),
        findsOneWidget,
      );
      expect(
        _inDrawer(
          "Automatique : même montant, au plus 3 jours d'écart avant ou "
          'après, même sur le mois précédent ; la plus proche en date '
          "l'emporte.",
        ),
        findsOneWidget,
      );
    });

    testWidgets('toucher dehors ferme le drawer', (tester) async {
      await _open(tester);
      await _openRow(tester, 'demo-k2');
      expect(_inDrawer('Lier automatiquement'), findsOneWidget);

      await tester.tapAt(const Offset(400, 20));
      await _settle(tester);

      expect(_drawer, findsNothing);
    });

    testWidgets('Ajouter : sous-titre catégorie par défaut, date et montant', (
      tester,
    ) async {
      await _open(tester);
      await _openRow(tester, 'demo-k1');

      expect(
        _inDrawer(
          "Divers (par défaut) · −67,00 € · Aujourd'hui, modifiable ensuite",
        ),
        findsOneWidget,
      );
    });
  });

  group('Cas 1 : PAYPAL *SPOTIFY, lien automatique', () {
    testWidgets('sous-titre de la candidate et lien sans boîte de dialogue', (
      tester,
    ) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k2');

      expect(
        _inDrawer('« Spotify » · 25 nov. (−2 j) · −10,99 €'),
        findsOneWidget,
      );

      await _tap(tester, _inDrawer('Lier automatiquement'));

      expect(find.text('Montants différents'), findsNothing);
      expect(find.text('« Spotify » liée'), findsOneWidget);
      expect(_drawer, findsNothing);
      final spotify = await _entry(tester, db, 'tx-16');
      expect(spotify.bankReference, 'demo-k2');
      expect(spotify.source, TransactionSource.matched);
      expect(spotify.amount, const Money(-1099));
      expect(spotify.date, DateTime(2026, 11, 25));
    });

    testWidgets('Annuler du toast remet la saisie comme avant', (tester) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k2');
      await _tap(tester, _inDrawer('Lier automatiquement'));

      await _toastUndo(tester);

      final spotify = await _entry(tester, db, 'tx-16');
      expect(spotify.bankReference, isNull);
      expect(spotify.source, TransactionSource.manual);
      expect(spotify.amount, const Money(-1099));
    });

    testWidgets('candidate liée ailleurs : mention, toast et Annuler', (
      tester,
    ) async {
      final seeded = await tester.runAsync(_spotifyLinkedElsewhere);
      final db = await _open(tester, database: seeded);
      await _openRow(tester, 'demo-k2');

      expect(
        _inDrawer(
          '« Spotify » · 25 nov. (−2 j) · −10,99 € · déjà liée ailleurs : '
          "l'ancien lien sera défait",
        ),
        findsOneWidget,
      );

      await _tap(tester, _inDrawer('Lier automatiquement'));

      expect(
        find.text('« Spotify » liée · ancien lien défait'),
        findsOneWidget,
      );
      expect((await _entry(tester, db, 'tx-16')).bankReference, 'demo-k2');
      expect(await tester.runAsync(() => storedStatus(db, 'old-k')), 'pending');

      await _toastUndo(tester);

      final spotify = await _entry(tester, db, 'tx-16');
      expect(spotify.bankReference, 'old-k');
      expect(spotify.source, TransactionSource.matched);
      expect(await tester.runAsync(() => storedStatus(db, 'old-k')), 'done');
    });
  });

  group('Cas 2 : PRLV BASIC FIT, mois précédent', () {
    testWidgets('la candidate du 31 oct. est proposée puis liée', (
      tester,
    ) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k13');

      expect(
        _inDrawer('« Salle de sport » · 31 oct. (−2 j) · −29,90 €'),
        findsOneWidget,
      );

      await _tap(tester, _inDrawer('Lier automatiquement'));

      expect(find.text('« Salle de sport » liée'), findsOneWidget);
      final gym = await _entry(tester, db, 'tx-19');
      expect(gym.bankReference, 'demo-k13');
      expect(gym.date, DateTime(2026, 10, 31));
    });

    testWidgets('Choisir s\'ouvre sur le jour le plus proche : 31 oct.', (
      tester,
    ) async {
      await _open(tester, height: 900);
      await _openRow(tester, 'demo-k13');

      await _tap(tester, _inDrawer('Choisir une opération'));

      final heading = _inDrawer('31 oct.');
      expect(heading, findsOneWidget);
      final rect = tester.getRect(heading);
      expect(rect.top, greaterThanOrEqualTo(0));
      expect(rect.bottom, lessThanOrEqualTo(900));
      expect(_inDrawer('Salle de sport'), findsOneWidget);
    });
  });

  group('Cas 3 : CB LECLERC DRIVE, aucune candidate', () {
    testWidgets('bouton grisé et explication', (tester) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k10');

      expect(
        _inDrawer(
          'Aucune opération du même montant à 3 jours près : choisissez-la '
          'dans la liste',
        ),
        findsOneWidget,
      );

      await tester.tap(_inDrawer('Lier automatiquement'));
      await _settle(tester);

      expect(_drawer, findsOneWidget);
      expect((await _entry(tester, db, 'tx-20')).bankReference, isNull);
    });
  });

  group('Cas 4 : CB SUMUP › Choisir › Le Petit Bistrot', () {
    Future<AppDatabase> openPick(WidgetTester tester) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k4');
      await _tap(tester, _inDrawer('Choisir une opération'));
      return db;
    }

    testWidgets('vue sélection : titre, rappel BANQUE, recherche, note', (
      tester,
    ) async {
      await openPick(tester);

      expect(_inDrawer('Choisir une opération'), findsOneWidget);
      expect(_inDrawer('BANQUE'), findsOneWidget);
      expect(_inDrawer('CB SUMUP *LE PETIT BIS'), findsOneWidget);
      expect(find.text('Rechercher une opération'), findsOneWidget);
      expect(_inDrawer('Lier automatiquement'), findsNothing);
      expect(
        _inDrawer(
          'Une opération déjà liée perd son ancien lien. Si le montant '
          'diffère, vous confirmez la correction avant de lier.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('lignes : compte, lien porté, même montant, liées comprises', (
      tester,
    ) async {
      await _open(tester);
      await _openRow(tester, 'demo-k2');
      await _tap(tester, _inDrawer('Choisir une opération'));

      expect(_inDrawer('Spotify'), findsOneWidget);
      expect(_inDrawer('même montant'), findsOneWidget);
      expect(_inDrawer('Carrefour City'), findsOneWidget);
      expect(
        _inDrawer('Courant · liée à CB CARREFOUR CITY 25/11'),
        findsOneWidget,
      );
      expect(_inDrawer('Cinéma'), findsOneWidget);
      expect(_inDrawer('Joint · liée à CB PATHE BEAUGRENELLE'), findsOneWidget);
    });

    testWidgets('recherche par libellé ou catégorie', (tester) async {
      await openPick(tester);

      await tester.enterText(
        find.descendant(of: _drawer, matching: find.byType(EditableText)),
        'restaurants',
      );
      await _settle(tester);

      expect(_inDrawer('Restaurant'), findsOneWidget);
      expect(_inDrawer('Le Petit Bistrot'), findsOneWidget);
      expect(_inDrawer('Spotify'), findsNothing);
    });

    testWidgets('montant différent : avertissement, Annuler ne change rien', (
      tester,
    ) async {
      final db = await openPick(tester);

      await _tap(tester, _inDrawer('Le Petit Bistrot'));

      expect(find.text('Écart de montant'), findsOneWidget);
      expect(find.text('Montants différents'), findsOneWidget);
      expect(
        find.text(
          '« Le Petit Bistrot » vaut −45,00 € dans l\'app et −54,00 € à la '
          'banque (écart −9,00 €). En liant, l\'opération de l\'app sera '
          'corrigée à −54,00 €.',
        ),
        findsOneWidget,
      );
      expect(find.text('Lier et corriger'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await _settle(tester);

      expect(find.text('Montants différents'), findsNothing);
      expect(_drawer, findsOneWidget);
      expect(find.text('Rechercher une opération'), findsOneWidget);
      final bistro = await _entry(tester, db, 'tx-15');
      expect(bistro.amount, const Money(-4500));
      expect(bistro.bankReference, isNull);
      expect(bistro.source, TransactionSource.manual);
    });

    testWidgets('Lier et corriger : montant, lien, toast, drawer fermé', (
      tester,
    ) async {
      final db = await openPick(tester);
      await _tap(tester, _inDrawer('Le Petit Bistrot'));

      await tester.tap(find.text('Lier et corriger'));
      await _settle(tester);

      expect(_drawer, findsNothing);
      expect(
        find.text('« Le Petit Bistrot » liée · montant corrigé à −54,00 €'),
        findsOneWidget,
      );
      final bistro = await _entry(tester, db, 'tx-15');
      expect(bistro.amount, const Money(-5400));
      expect(bistro.bankReference, 'demo-k4');
      expect(bistro.source, TransactionSource.matched);
      expect(bistro.date, DateTime(2026, 11, 26));
    });

    testWidgets('Annuler du toast : montant, source et lien d\'avant', (
      tester,
    ) async {
      final db = await openPick(tester);
      await _tap(tester, _inDrawer('Le Petit Bistrot'));
      await tester.tap(find.text('Lier et corriger'));
      await _settle(tester);

      await _toastUndo(tester);

      final bistro = await _entry(tester, db, 'tx-15');
      expect(bistro.amount, const Money(-4500));
      expect(bistro.bankReference, isNull);
      expect(bistro.source, TransactionSource.manual);
    });

    testWidgets('montant identique : lien direct sans avertissement', (
      tester,
    ) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k2');
      await _tap(tester, _inDrawer('Choisir une opération'));

      await _tap(tester, _inDrawer('Spotify'));

      expect(find.text('Montants différents'), findsNothing);
      expect(find.text('« Spotify » liée'), findsOneWidget);
      expect(_drawer, findsNothing);
      expect((await _entry(tester, db, 'tx-16')).bankReference, 'demo-k2');
    });
  });

  group('Cas 5 : PRLV NAVIGO, déjà liée', () {
    testWidgets('bloc LIÉE, bouton grisé, Ajouter grisé', (tester) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k11');

      expect(_inDrawer('LIÉE'), findsOneWidget);
      expect(_inDrawer('Navigo'), findsOneWidget);
      expect(
        _inDrawer('8 nov. (même jour) · Courant · −86,40 €'),
        findsOneWidget,
      );
      expect(_inDrawer('Délier'), findsOneWidget);
      expect(
        _inDrawer("Déjà liée à l'opération la plus probable"),
        findsOneWidget,
      );
      expect(
        _inDrawer('Déjà liée : déliez-la pour en faire une nouvelle opération'),
        findsOneWidget,
      );

      await tester.tap(_inDrawer('Ajouter comme nouvelle opération'));
      await _settle(tester);

      expect(_drawer, findsOneWidget);
      expect((await _entry(tester, db, 'tx-04')).bankReference, 'demo-k11');
    });

    testWidgets('Délier : toast, source gardée, Annuler restaure', (
      tester,
    ) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k11');

      await _tap(tester, _inDrawer('Délier'));

      expect(find.text('« Navigo » déliée de la banque'), findsOneWidget);
      expect(_drawer, findsNothing);
      var navigo = await _entry(tester, db, 'tx-04');
      expect(navigo.bankReference, isNull);
      expect(navigo.source, TransactionSource.bank);
      expect(
        await tester.runAsync(() => storedStatus(db, 'demo-k11')),
        'pending',
      );

      await _toastUndo(tester);

      navigo = await _entry(tester, db, 'tx-04');
      expect(navigo.bankReference, 'demo-k11');
      expect(navigo.source, TransactionSource.bank);
      expect(await tester.runAsync(() => storedStatus(db, 'demo-k11')), 'done');
    });

    testWidgets('Choisir : la ligne liée à cette transaction', (tester) async {
      await _open(tester);
      await _openRow(tester, 'demo-k11');

      await _tap(tester, _inDrawer('Choisir une opération'));

      expect(_inDrawer('Courant · liée à cette transaction'), findsOneWidget);
    });
  });

  group('Cas 6 : CB SNCF › Ajouter', () {
    testWidgets('crée l\'opération liée, toast, drawer fermé, Annuler', (
      tester,
    ) async {
      final db = await _open(tester);
      await _openRow(tester, 'demo-k1');

      await _tap(tester, _inDrawer('Ajouter comme nouvelle opération'));

      expect(
        find.text('« SNCF CONNECT PARIS » ajoutée dans Divers et liée'),
        findsOneWidget,
      );
      expect(_drawer, findsNothing);
      final carriers = (await tester.runAsync(
        () => DriftTransactionRepository(db).watchAll().first,
      ))!.where((t) => t.bankReference == 'demo-k1').toList();
      expect(carriers, hasLength(1));
      expect(carriers.single.label, 'SNCF CONNECT PARIS');
      expect(carriers.single.amount, const Money(-6700));
      expect(carriers.single.source, TransactionSource.bank);
      expect(carriers.single.categoryId, 'cat-misc');
      expect(carriers.single.accountId, 'acc-current');
      expect(carriers.single.date, DateTime(2026, 11, 27));

      await _toastUndo(tester);

      final after = (await tester.runAsync(
        () => DriftTransactionRepository(db).watchAll().first,
      ))!.where((t) => t.bankReference == 'demo-k1');
      expect(after, isEmpty);
    });
  });
}
