import 'package:budget/application/bank_links.dart';
import 'package:budget/application/providers.dart';
import 'package:budget/data/banking/fake_bank_source.dart';
import 'package:budget/data/db/database.dart';
import 'package:budget/data/demo/demo_bank_source.dart';
import 'package:budget/data/demo/demo_data.dart';
import 'package:budget/domain/model/transaction_source.dart';
import 'package:budget/domain/money.dart';
import 'package:budget/ui/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/sync_setup.dart';

// Literal amounts: U+00A0 precedes the euro sign, U+2212 is the minus.
const _gap = 'sync.gap.acc-current';

/// The demo bank, but its balance is the app's after SNCF and Le Petit
/// Bistrot are associated: 2 072,62 €.
class _AlmostRightBank extends DemoBankSource {
  @override
  Future<Money?> fetchBalance(String accountId) async =>
      accountId == DemoData.currentAccountId ? const Money(207262) : null;
}

/// The demo bank, whose balance is above the app's by 51,38 €.
class _RichBank extends DemoBankSource {
  @override
  Future<Money?> fetchBalance(String accountId) async =>
      accountId == DemoData.currentAccountId ? const Money(220000) : null;
}

/// A bank with no history, only the demo balance.
class _BalanceOnlyBank extends FakeBankSource {
  @override
  Future<List<String>> linkedAccountIds() async => [DemoData.currentAccountId];

  @override
  Future<Money?> fetchBalance(String accountId) async =>
      accountId == DemoData.currentAccountId
      ? DemoBankSource.currentBalance
      : null;
}

/// Lets Drift's real-time work finish: a sync runs several queries, each
/// needing a real event-loop turn, then settles the frames.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

/// Opens the Synchro tab on the demo and taps "Synchroniser maintenant".
Future<void> _openSync(
  WidgetTester tester, {
  FakeBankSource? bank,
  AppDatabase? database,
  bool sync = true,
  Locale locale = const Locale('fr'),
}) async {
  tester.view.physicalSize = const Size(800, 3600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final source = bank ?? DemoBankSource();
  await pumpApp(
    tester,
    database: database,
    locale: locale,
    overrides: [bankSourceProvider.overrideWithValue(source)],
  );
  await _settle(tester);
  await tester.tap(
    find.byTooltip(locale.languageCode == 'fr' ? 'Synchro' : 'Sync').last,
  );
  await _settle(tester);
  if (sync) {
    await tester.tap(
      find.text(
        locale.languageCode == 'fr' ? 'Synchroniser maintenant' : 'Sync now',
      ),
    );
    await _settle(tester);
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(BudgetApp)));

Finder _in(String key, Finder matching) =>
    find.descendant(of: find.byKey(Key(key)), matching: matching);

Finder _barBadge(String count) => find.descendant(
  of: find.byTooltip('Synchro').last,
  matching: find.text(count),
);

Future<void> _openDialog(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('$_gap.open')));
  await tester.tap(find.byKey(const Key('$_gap.open')));
  await _settle(tester);
}

/// Adds SNCF from the bank then links Le Petit Bistrot to its line, amount
/// corrected: the same as the user does in Associations.
Future<void> _associate(WidgetTester tester) async {
  final c = _container(tester);
  await tester.runAsync(() async {
    await c.read(linkBankTransactionProvider)(
      'demo-k4',
      'tx-15',
      correctAmount: true,
    );
  });
  await _settle(tester);
  await tester.runAsync(() async {
    await c.read(addFromBankProvider)('demo-k1');
  });
  await _settle(tester);
}

Future<List<String>> _adjustmentAmounts(WidgetTester tester) async {
  final all = (await tester.runAsync(
    () =>
        _container(tester).read(transactionRepositoryProvider).watchAll().first,
  ))!;
  return [
    for (final t in all)
      if (t.source == TransactionSource.adjustment) '${t.amount.cents}',
  ];
}

void main() {
  group('cartes de la Synchro', () {
    testWidgets('de haut en bas : Open banking, Associations, Écart de solde, '
        'Règles apprises', (tester) async {
      await _openSync(tester);

      double top(Finder f) => tester.getTopLeft(f).dy;
      final header = top(find.byKey(const Key('sync.header')));
      final associations = top(find.byKey(const Key('sync.associations')));
      final gap = top(find.byKey(const Key(_gap)));
      final rules = top(find.text('Règles apprises'));
      expect(header, lessThan(associations));
      expect(associations, lessThan(gap));
      expect(gap, lessThan(rules));
    });

    testWidgets('la tuile du milieu de la carte Open banking est « Non '
        'saisies » : les 6 transactions bancaires non saisies, tous comptes', (
      tester,
    ) async {
      await _openSync(tester);

      expect(_in('sync.header', find.text('Non saisies')), findsOneWidget);
      expect(_in('sync.header', find.text('6')), findsOneWidget);
      expect(_in('sync.header', find.text('À vérifier')), findsNothing);
      expect(_in('sync.header', find.text('Rapprochées auto')), findsOneWidget);
      expect(_in('sync.header', find.text('Règles')), findsOneWidget);
    });

    testWidgets('plus aucune carte de Régularisation, même après une synchro '
        'qui en aurait produit', (tester) async {
      final source = fiveCasesSource();
      final db = (await tester.runAsync(
        () => syncedDemoDatabase(source: source),
      ))!;
      await _openSync(tester, bank: source, database: db);

      for (final kind in [
        'Nouvelle transaction',
        'Écart de montant',
        'Libellé à lier',
        'Virement interne',
        'Saisie non trouvée',
      ]) {
        expect(find.text(kind), findsNothing, reason: kind);
      }
      for (final action in [
        'Ajouter',
        'Ignorer',
        'Lier',
        'Lier + créer une règle',
        'Payé en espèces',
        'Compris',
      ]) {
        expect(find.text(action), findsNothing, reason: action);
      }
      expect(find.text('BANQUE'), findsNothing);
      expect(find.text('SAISIE'), findsNothing);
    });
  });

  group('carte Écart de solde de la démo', () {
    testWidgets('pastille, date · compte, tuiles 3 / 2 / 5', (tester) async {
      await _openSync(tester);

      expect(_in(_gap, find.text('Écart de solde')), findsOneWidget);
      expect(_in(_gap, find.text('27 nov. · Courant')), findsOneWidget);
      for (final (key, label, count) in [
        ('pending', 'En attente', '3'),
        ('absent', 'Introuvables', '2'),
        ('unentered', 'Non saisies', '5'),
      ]) {
        expect(_in('$_gap.$key', find.text(label)), findsOneWidget);
        expect(_in('$_gap.$key', find.text(count)), findsOneWidget);
      }
      expect(
        _in('$_gap.pending', find.byIcon(Icons.schedule_rounded)),
        findsOneWidget,
      );
    });

    testWidgets('chaque tuile a un libellé Semantics explicatif', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _openSync(tester);

      for (final (key, label, count) in [
        ('pending', 'En attente', '3'),
        ('absent', 'Introuvables', '2'),
        ('unentered', 'Non saisies', '5'),
      ]) {
        final semantics = tester.getSemantics(find.byKey(Key('$_gap.$key')));
        expect(semantics.label, contains(label), reason: key);
        expect(semantics.label, contains(count), reason: key);
        expect(
          semantics.label.length,
          greaterThan(label.length + 8),
          reason: key,
        );
      }
      handle.dispose();
    });

    testWidgets('lignes BANQUE et SAISIE, texte et bouton', (tester) async {
      await _openSync(tester);

      expect(_in(_gap, find.text('BANQUE')), findsOneWidget);
      expect(_in(_gap, find.text('Solde banque')), findsOneWidget);
      expect(_in(_gap, find.text('2 064,02 €')), findsOneWidget);
      expect(_in(_gap, find.text('SAISIE')), findsOneWidget);
      expect(_in(_gap, find.text('Solde app')), findsOneWidget);
      expect(_in(_gap, find.text('2 148,62 €')), findsOneWidget);
      expect(
        _in(
          _gap,
          find.text(
            "L'app affiche 84,60 € de plus que la banque. Associez les "
            "transactions pour l'expliquer, ou corrigez l'écart.",
          ),
        ),
        findsOneWidget,
      );
      expect(_in('$_gap.open', find.text("Corriger l'écart")), findsOneWidget);
    });

    testWidgets('pastille « 7 à vérifier » et badge 7 : 6 non saisies et 1 '
        'carte d\'écart', (tester) async {
      await _openSync(tester);

      expect(_in('sync.status', find.text('7 à vérifier')), findsOneWidget);
      expect(_barBadge('7'), findsOneWidget);
    });

    testWidgets('associer SNCF et Le Petit Bistrot recalcule tuiles, solde '
        'app et texte, sans synchro', (tester) async {
      await _openSync(tester);

      await _associate(tester);

      for (final (key, count) in [
        ('pending', '2'),
        ('absent', '2'),
        ('unentered', '3'),
      ]) {
        expect(_in('$_gap.$key', find.text(count)), findsOneWidget);
      }
      expect(_in(_gap, find.text('2 072,62 €')), findsOneWidget);
      expect(
        _in(_gap, find.textContaining("L'app affiche 8,60 € de plus")),
        findsOneWidget,
      );
      expect(_in('sync.status', find.text('5 à vérifier')), findsOneWidget);
    });

    testWidgets("de moins que la banque quand l'app est en dessous", (
      tester,
    ) async {
      await _openSync(tester, bank: _RichBank());

      expect(
        _in(
          _gap,
          find.textContaining("L'app affiche 51,38 € de moins que la banque."),
        ),
        findsOneWidget,
      );
    });
  });

  group("boîte de dialogue Corriger l'écart", () {
    testWidgets('pastille, titre, ligne de l\'opération, phrase « Il reste… », '
        'boutons', (tester) async {
      await _openSync(tester);

      await _openDialog(tester);

      expect(find.text("Corriger l'écart ?"), findsOneWidget);
      // The pill and the label of the line to create.
      expect(find.text('Ajustement de solde'), findsNWidgets(2));
      expect(find.text("Divers · Courant · aujourd'hui"), findsOneWidget);
      expect(find.text('−84,60 €'), findsWidgets);
      expect(
        find.textContaining(
          "Cette opération sera créée pour aligner le Courant sur la banque "
          '(2 064,02 €).',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining(
          "Il reste 5 non saisies, 2 introuvables, 3 en attente : "
          "associez-les d'abord si elles expliquent l'écart.",
        ),
        findsOneWidget,
      );
      expect(find.text('Annuler'), findsOneWidget);
      expect(find.text("Créer l'ajustement"), findsOneWidget);
    });

    testWidgets('la phrase « Il reste… » disparaît quand il ne reste rien', (
      tester,
    ) async {
      final db = (await tester.runAsync(() async {
        final db = await demoDatabase();
        await db.delete(db.bankTransactions).go();
        return db;
      }))!;
      await _openSync(tester, bank: _BalanceOnlyBank(), database: db);

      await _openDialog(tester);

      expect(find.text("Corriger l'écart ?"), findsOneWidget);
      expect(find.textContaining('Cette opération sera créée'), findsOneWidget);
      expect(find.textContaining('Il reste'), findsNothing);
    });

    testWidgets('écart négatif : Autre revenu et montant positif', (
      tester,
    ) async {
      await _openSync(tester, bank: _RichBank());

      await _openDialog(tester);

      expect(find.text("Autre revenu · Courant · aujourd'hui"), findsOneWidget);
      expect(find.text('+51,38 €'), findsWidgets);
    });

    testWidgets('Annuler ferme la boîte et ne crée rien', (tester) async {
      await _openSync(tester);
      await _openDialog(tester);

      await tester.tap(find.text('Annuler'));
      await _settle(tester);

      expect(find.text("Corriger l'écart ?"), findsNothing);
      expect(await _adjustmentAmounts(tester), isEmpty);
      expect(_in(_gap, find.text('2 148,62 €')), findsOneWidget);
      expect(_in('$_gap.open', find.text("Corriger l'écart")), findsOneWidget);
    });

    testWidgets("Créer l'ajustement : toast, état fait, soldes identiques", (
      tester,
    ) async {
      await _openSync(tester);
      await _openDialog(tester);

      await tester.tap(find.text("Créer l'ajustement"));
      await _settle(tester);

      expect(await _adjustmentAmounts(tester), ['-8460']);
      expect(
        find.text('Ajustement de −84,60 € ajouté dans Divers'),
        findsOneWidget,
      );
      expect(find.text('Annuler'), findsOneWidget);
      expect(
        _in(_gap, find.text('Écart corrigé · ajustement de −84,60 €')),
        findsOneWidget,
      );
      expect(
        _in(
          _gap,
          find.text("Les soldes de l'app et de la banque sont identiques."),
        ),
        findsOneWidget,
      );
      expect(_in(_gap, find.text('2 064,02 €')), findsNWidgets(2));
      expect(find.byKey(const Key('$_gap.open')), findsNothing);
      expect(_in('sync.status', find.text('6 à vérifier')), findsOneWidget);
    });

    testWidgets("Annuler du toast retire l'ajustement et rend l'écart", (
      tester,
    ) async {
      await _openSync(tester);
      await _openDialog(tester);
      await tester.tap(find.text("Créer l'ajustement"));
      await _settle(tester);

      await tester.tap(find.text('Annuler'));
      await _settle(tester);

      expect(await _adjustmentAmounts(tester), isEmpty);
      expect(_in(_gap, find.text('2 148,62 €')), findsOneWidget);
      expect(_in('$_gap.open', find.text("Corriger l'écart")), findsOneWidget);
      expect(find.textContaining('Écart corrigé'), findsNothing);
    });
  });

  group('écart nul', () {
    testWidgets("texte « Les soldes de l'app et de la banque sont "
        "identiques. » et pas de bouton", (tester) async {
      await _openSync(tester, bank: _AlmostRightBank());
      expect(find.byKey(const Key('$_gap.open')), findsOneWidget);

      await _associate(tester);

      expect(
        _in(
          _gap,
          find.text("Les soldes de l'app et de la banque sont identiques."),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('$_gap.open')), findsNothing);
      expect(find.textContaining("L'app affiche"), findsNothing);
      expect(find.textContaining('Écart corrigé'), findsNothing);
      // 4 bank lines are still not entered: the gap card no longer counts.
      expect(_in('sync.status', find.text('4 à vérifier')), findsOneWidget);
    });
  });

  group('en anglais', () {
    testWidgets('the Balance gap card and its button', (tester) async {
      await _openSync(tester, locale: const Locale('en'));

      expect(_in(_gap, find.text('Balance gap')), findsOneWidget);
      expect(find.byKey(const Key('$_gap.open')), findsOneWidget);
      expect(find.text('Open banking · 3 accounts'), findsOneWidget);
    });
  });
}
