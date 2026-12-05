import 'package:budget/application/navigation.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/repositories/drift_bank_sync_repository.dart';
import 'package:budget/ui/app.dart';
import 'package:budget/ui/theme/palettes.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/bank_links_setup.dart';
import '../../../helpers/pump_app.dart';

// Literal amounts: U+00A0 precedes the euro sign, U+2212 is the minus.
const _help =
    "Touchez une transaction bancaire pour l'associer à une opération de "
    "l'app. Une opération associée garde sa date ; si son montant diffère de "
    "la banque, l'app propose de le corriger.";

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Mounts the app on the Synchro tab (the bank is forbidden: [bank] counts
/// every call made to it).
Future<ForbiddenBankSource> _openSync(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
  AppDatabase? database,
}) async {
  tester.view.physicalSize = const Size(800, 3600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final bank = ForbiddenBankSource();
  await pumpApp(
    tester,
    locale: locale,
    database: database,
    overrides: [bankSourceProvider.overrideWithValue(bank)],
  );
  await tester.tap(
    find.byTooltip(locale.languageCode == 'fr' ? 'Synchro' : 'Sync').last,
  );
  await _settle(tester);
  return bank;
}

Future<ForbiddenBankSource> _openAssociations(
  WidgetTester tester, {
  Locale locale = const Locale('fr'),
  AppDatabase? database,
}) async {
  final bank = await _openSync(tester, locale: locale, database: database);
  await tester.tap(find.byKey(const Key('sync.associations')));
  await _settle(tester);
  return bank;
}

/// Demo database whose unentered bank lines are gone: everything is linked.
Future<AppDatabase> _allLinked() async {
  final db = (await demoDatabase());
  await (db.delete(db.bankTransactions)..where(
        (t) => t.reference.isIn([
          'demo-k1',
          'demo-k2',
          'demo-k4',
          'demo-k9',
          'demo-k10',
          'demo-k13',
        ]),
      ))
      .go();
  return db;
}

final _rows = find.byWidgetPredicate((w) {
  final key = w.key;
  return key is ValueKey<String> && key.value.startsWith('associations.row.');
});

Finder _within(Finder of, Finder matching) =>
    find.descendant(of: of, matching: matching);

Color? _fill(WidgetTester tester, Key key) {
  final box =
      tester.widget<Container>(find.byKey(key)).decoration as BoxDecoration?;
  return box?.color;
}

void main() {
  group('Synchro : carte Associations', () {
    testWidgets('titre, sous-titre et pastille du nombre de non saisies', (
      tester,
    ) async {
      await _openSync(tester);
      final card = find.byKey(const Key('sync.associations'));
      expect(_within(card, find.text('Associations')), findsOneWidget);
      expect(
        _within(card, find.text('6 transactions bancaires non saisies')),
        findsOneWidget,
      );
      expect(_within(card, find.text('6')), findsOneWidget);
    });

    testWidgets('tout est lié : sous-titre dédié, pas de pastille', (
      tester,
    ) async {
      final db = await tester.runAsync(_allLinked);
      await _openSync(tester, database: db);
      final card = find.byKey(const Key('sync.associations'));
      expect(
        _within(
          card,
          find.text('Toutes les transactions bancaires sont liées'),
        ),
        findsOneWidget,
      );
      expect(_within(card, find.text('0')), findsNothing);
    });

    testWidgets('la carte est sous la carte Open banking', (tester) async {
      await _openSync(tester);
      final header = tester.getTopLeft(find.byKey(const Key('sync.header')));
      final card = tester.getTopLeft(
        find.byKey(const Key('sync.associations')),
      );
      expect(card.dy, greaterThan(header.dy));
      // And above the items awaiting a decision.
      expect(find.text('Règles apprises'), findsOneWidget);
      expect(
        card.dy,
        lessThan(tester.getTopLeft(find.text('Règles apprises')).dy),
      );
    });

    testWidgets(
      'ouvre l\'écran, onglet Synchro sélectionné, retour à Synchro',
      (tester) async {
        await _openAssociations(tester);
        expect(find.text('Associations'), findsOneWidget);
        expect(find.byKey(const Key('shell.navBar')), findsOneWidget);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(BudgetApp)),
        );
        expect(container.read(mainTabProvider), MainTab.sync);

        await tester.tap(find.byTooltip('Retour').last);
        await _settle(tester);
        expect(find.byKey(const Key('sync.associations')), findsOneWidget);
        expect(find.text('Open banking · 3 comptes'), findsOneWidget);
        expect(container.read(mainTabProvider), MainTab.sync);
      },
    );
  });

  group('AssociationsScreen', () {
    testWidgets(
      'en-tête : pastille, titre, sous-titre avec la dernière synchro',
      (tester) async {
        final db = (await tester.runAsync(demoDatabase))!;
        await tester.runAsync(
          () =>
              DriftBankSyncRepository(db)
                  .setLastSync(DateTime(2026, 11, 27, 6, 2)),
        );
        await _openAssociations(tester, database: db);
        expect(find.text('6 non saisies'), findsOneWidget);
        expect(
          _fill(tester, const Key('associations.status')),
          tester.element(find.text('Associations')).palette.a3,
        );
        expect(
          find.text(
            "Historique de la banque · dernière synchro aujourd'hui 06:02",
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('tout est lié : pastille Tout est lié sur a2', (tester) async {
      final db = await tester.runAsync(_allLinked);
      await _openAssociations(tester, database: db);
      expect(find.text('Tout est lié'), findsOneWidget);
      expect(
        _fill(tester, const Key('associations.status')),
        tester.element(find.text('Associations')).palette.a2,
      );
      expect(find.text('16 transactions · banque'), findsOneWidget);
      expect(find.text('16 / 16 liées'), findsOneWidget);
    });

    testWidgets('démo : 22 transactions, 16 / 22 liées, CB SNCF en tête', (
      tester,
    ) async {
      await _openAssociations(tester);
      expect(find.text('22 transactions · banque'), findsOneWidget);
      expect(find.text('16 / 22 liées'), findsOneWidget);
      expect(find.text('Rechercher un libellé bancaire'), findsOneWidget);
      expect(find.text('Toutes'), findsOneWidget);
      expect(find.text('Non saisies'), findsOneWidget);
      expect(find.text('Liées'), findsOneWidget);
      expect(find.text('Tous les comptes'), findsOneWidget);
      expect(find.text('Joint'), findsOneWidget);

      final today = tester.getTopLeft(find.text("Aujourd'hui"));
      final sncf = tester.getTopLeft(find.text('CB SNCF CONNECT PARIS'));
      final spotify = tester.getTopLeft(find.text('PAYPAL *SPOTIFY 35314'));
      expect(sncf.dy, greaterThan(today.dy));
      expect(spotify.dy, greaterThan(sncf.dy));
      expect(find.text('Hier'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Hier')).dy, greaterThan(spotify.dy));
    });

    testWidgets('en-tête de jour : le total des débits', (tester) async {
      await _openAssociations(tester);
      expect(find.text('−77,99 €'), findsOneWidget);
      expect(find.text('−77,40 €'), findsOneWidget);
    });

    testWidgets('ligne non saisie : libellé, sous-titre, montant, Semantics', (
      tester,
    ) async {
      await _openAssociations(tester);
      final row = find.byKey(const Key('associations.row.demo-k1'));
      expect(_within(row, find.text('CB SNCF CONNECT PARIS')), findsOneWidget);
      expect(
        _within(row, find.text("Courant · non saisie dans l'app")),
        findsOneWidget,
      );
      expect(_within(row, find.text('−67,00 €')), findsOneWidget);
      expect(
        _within(row, find.bySemanticsLabel("Non saisie dans l'app")),
        findsOneWidget,
      );
    });

    testWidgets('ligne liée : libellé de l\'opération, crédit signé en vert', (
      tester,
    ) async {
      await _openAssociations(tester);
      final row = find.byKey(const Key('associations.row.demo-k6'));
      expect(
        _within(row, find.text('VIR CPAM PARIS REMB SOINS')),
        findsOneWidget,
      );
      expect(
        _within(row, find.text('Courant · Remboursement santé')),
        findsOneWidget,
      );
      final amount = tester.widget<Text>(_within(row, find.text('+18,50 €')));
      expect(amount.style?.color, tester.element(row).palette.positive);
      expect(
        _within(row, find.bySemanticsLabel('Liée à « Remboursement santé »')),
        findsOneWidget,
      );
      expect(
        _within(row, find.bySemanticsLabel("Non saisie dans l'app")),
        findsNothing,
      );
    });

    testWidgets('Non saisies : 6 lignes, la ligne SNCF est là', (tester) async {
      await _openAssociations(tester);
      await tester.tap(find.text('Non saisies'));
      await _settle(tester);
      expect(find.text('6 transactions · banque'), findsOneWidget);
      expect(find.text('CB SNCF CONNECT PARIS'), findsOneWidget);
      expect(find.text('CB CARREFOUR CITY 25/11'), findsNothing);
      expect(_rows, findsNWidgets(6));
      // The counter of the account line does not follow the segment.
      expect(find.text('16 / 22 liées'), findsOneWidget);
    });

    testWidgets('Liées : 16 lignes, sans la ligne SNCF', (tester) async {
      await _openAssociations(tester);
      await tester.tap(find.text('Liées'));
      await _settle(tester);
      expect(find.text('16 transactions · banque'), findsOneWidget);
      expect(find.text('CB SNCF CONNECT PARIS'), findsNothing);
      expect(find.text('VIR SEPA SALAIRE ACME'), findsOneWidget);
      expect(_rows, findsNWidgets(16));
    });

    testWidgets('pastille Joint : seulement le Compte joint', (tester) async {
      await _openAssociations(tester);
      await tester.tap(find.text('Joint'));
      await _settle(tester);
      expect(find.text('5 transactions · banque'), findsOneWidget);
      expect(find.text('4 / 5 liées'), findsOneWidget);
      expect(find.text('CB PHARMACIE DU MARCHE'), findsOneWidget);
      expect(find.text('CB PATHE BEAUGRENELLE'), findsOneWidget);
      expect(find.text('CB LECLERC DRIVE'), findsOneWidget);
      expect(find.text('CB COURSES DU MOIS'), findsOneWidget);
      expect(find.text('CB RESTAURANT'), findsOneWidget);
      expect(find.text('CB SNCF CONNECT PARIS'), findsNothing);
      expect(find.text('1 non saisie'), findsOneWidget);
    });

    testWidgets('recherche « carrefour » : le libellé bancaire', (
      tester,
    ) async {
      await _openAssociations(tester);
      await tester.enterText(
        find.byKey(const Key('associations.search')),
        'carrefour',
      );
      await _settle(tester);
      expect(find.text('CB CARREFOUR CITY 25/11'), findsOneWidget);
      expect(find.text('CB SNCF CONNECT PARIS'), findsNothing);
      expect(find.text('1 transaction · banque'), findsOneWidget);
    });

    testWidgets('recherche « salaire » : le libellé de l\'opération liée', (
      tester,
    ) async {
      await _openAssociations(tester);
      await tester.enterText(
        find.byKey(const Key('associations.search')),
        'salaire',
      );
      await _settle(tester);
      expect(find.text('VIR SEPA SALAIRE ACME'), findsOneWidget);
      expect(find.text('CB SNCF CONNECT PARIS'), findsNothing);
    });

    testWidgets('états vides : Aucune transaction', (tester) async {
      await _openAssociations(tester);
      await tester.enterText(
        find.byKey(const Key('associations.search')),
        'zzzz',
      );
      await _settle(tester);
      expect(find.text('Aucune transaction'), findsOneWidget);
    });

    testWidgets('état vide du filtre Non saisies', (tester) async {
      final db = await tester.runAsync(_allLinked);
      await _openAssociations(tester, database: db);
      await tester.tap(find.text('Non saisies'));
      await _settle(tester);
      expect(
        find.text('Toutes les transactions bancaires sont saisies.'),
        findsOneWidget,
      );
      expect(find.text('Aucune transaction'), findsNothing);
    });

    testWidgets('texte d\'aide en bas', (tester) async {
      await _openAssociations(tester);
      expect(find.text(_help), findsOneWidget);
    });

    testWidgets('toucher une ligne ouvre le drawer', (tester) async {
      await _openAssociations(tester);
      expect(find.byKey(const Key('associations.drawer')), findsNothing);
      await tester.tap(find.text('CB SNCF CONNECT PARIS'));
      await _settle(tester);
      expect(find.byKey(const Key('associations.drawer')), findsOneWidget);
    });

    testWidgets('aucun appel à la banque : ouverture, filtre, recherche', (
      tester,
    ) async {
      final bank = await _openAssociations(tester);
      await tester.tap(find.text('Non saisies'));
      await _settle(tester);
      await tester.tap(find.text('Joint'));
      await _settle(tester);
      await tester.enterText(
        find.byKey(const Key('associations.search')),
        'leclerc',
      );
      await _settle(tester);
      expect(bank.calls, 0);
    });

    testWidgets('en anglais', (tester) async {
      await _openAssociations(tester, locale: const Locale('en'));
      expect(find.text('Associations'), findsOneWidget);
      expect(find.text('6 unentered'), findsOneWidget);
      expect(find.text('Search a bank label'), findsOneWidget);
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Unentered'), findsOneWidget);
      expect(find.text('Linked'), findsOneWidget);
      expect(find.text('22 transactions · bank'), findsOneWidget);
      expect(find.text('16 / 22 linked'), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.text('−€67.00'), findsOneWidget);
      expect(find.text('Courant · not entered in the app'), findsWidgets);
      expect(find.bySemanticsLabel('Not entered in the app'), findsWidgets);
    });
  });
}
