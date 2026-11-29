# Accueil : carte récap blanche, solde des comptes masqué à la place du reste à dépenser

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Carte récap blanche ; Solde sur la carte récap de l'accueil)

## À faire

- `MonthCard` n'utilise plus `DarkCard` : carte blanche (`palette.card`, rayon 28, padding 22), texte `ink`, libellés secondaires `#66666E`, séparateur `#EFEFF2`, anneau sur piste `#EFEFF2` avec l'arc en `palette.accent`. Pastille de statut inchangée. Ne pas toucher aux autres `DarkCard`.
- `lib/ui/screens/dashboard/month_card.dart` : retirer la rangée de tuiles (« Reste à dépenser », « Soit par jour », « Moyenne par mois ») et mettre à la place une tuile pleine largeur `Key('home.balance')`, toujours affichée (toutes périodes, passées comprises) :
  - fond `palette.soft`, rayon 16, icône œil en `#66666E` ;
  - libellé « Solde des comptes » (filtre « Tous les comptes ») ou « Solde · <nom du compte> » ;
  - valeur masquée « •••• € » par défaut, icône `Icons.visibility_off_outlined` ; affichée : le solde formaté (`Money.format`), icône `Icons.visibility_outlined` ;
  - appui = bascule affiché/masqué ; `Semantics(button: true)` avec le libellé « Afficher le solde » / « Masquer le solde », hauteur ≥ 48 dp ; le montant masqué n'est pas exposé à la sémantique.
- Solde : `totalBalanceProvider` (tous les comptes) ou `accountBalanceProvider(id)` (compte filtré), lus depuis l'écran d'accueil et passés à `MonthCard` (le widget reste sans provider). Tant que le solde charge, la tuile montre la valeur masquée.
- État affiché/masqué : un provider en mémoire (non persisté, `false` au démarrage), remis à `false` quand l'app passe en `AppLifecycleState.paused`. Changer de filtre de compte ou de période ne le touche pas.
- l10n (fr et en) : `balanceTile` (« Solde des comptes » / « Account balance »), `balanceTileAccount(name)` (« Solde · {name} » / « Balance · {name} »), `showBalance` / `hideBalance`. Supprimer `remainingTile`, `perDayTile`, `monthlyAverageTile` s'ils ne servent plus ailleurs ; idem `MonthSummary.remaining` / `perDay` / `monthlyAverage` et leurs tests s'ils n'ont plus d'usage.
- Mettre à jour les tests existants qui attendent « Reste à dépenser » / « Soit par jour » (dont `test/ui/screens/dashboard/home_period_test.dart`, `_remainingWeek`).
- Vérifier visuellement contre la maquette (accueil, masqué puis affiché, palettes Pastel et Océan).

## Critères d'acceptation

- [x] La carte récap de l'accueil a un fond blanc et un texte `ink` ; l'arc de l'anneau suit l'`accent` de la palette (Pastel puis Océan).
- [x] Les cartes noires des autres écrans (Statistiques, Comptes) ne changent pas.
- [x] L'accueil (DemoData, « Tous les comptes ») ne montre plus « Reste à dépenser », « Soit par jour » ni « Moyenne par mois ».
- [x] La tuile montre « Solde des comptes » et « •••• € » ; aucun montant de solde n'est visible ni lu par la sémantique.
- [x] Toucher la tuile affiche la somme des soldes des comptes (même valeur que le total de l'écran Comptes, 11 532,72 € dans la maquette) ; la retoucher la masque.
- [x] Filtre « Compte joint » avec le solde affiché : « Solde · Compte joint » et le solde du compte joint.
- [x] Changer de période (semaine, année, mois passé) garde la tuile et son état affiché/masqué.
- [x] Après `AppLifecycleState.paused` puis `resumed`, le solde est de nouveau masqué.
- [x] La tuile est un bouton sémantique ≥ 48 dp annoncé « Afficher le solde » puis « Masquer le solde ».
- [x] E2E : à l'accueil, le solde est masqué ; le toucher l'affiche.

## Baseline

`just test-summary` : 833 tests, All tests passed!

## Seams

- **Écran Accueil en test widget** (`pumpApp`, `DemoData`, `Clock` fixe) par `Key('home.balance')`, textes visibles et `Semantics` : attrape la disparition de « Reste à dépenser » / « Soit par jour » / « Moyenne par mois », le libellé selon le filtre (« Solde des comptes », « Solde · Compte joint »), le masquage par défaut (« •••• € », aucun montant de solde exposé à la sémantique), la bascule au toucher, la valeur égale au total de l'écran Comptes, le maintien sur changement de période, le re-masquage après `AppLifecycleState.paused` (`tester.binding.handleAppLifecycleStateChanged`), le bouton sémantique ≥ 48 dp. Rate les couleurs (carte blanche, arc `accent`, tuile `soft`) : vérifiées par capture `just shot` contre la maquette, palettes Pastel et Océan.
- **E2E `integration_test/`** : à l'accueil, le solde est masqué ; le toucher l'affiche.

## Red

- Fichiers de test : `test/ui/screens/dashboard/home_balance_tile_test.dart` (nouveau), `integration_test/home_balance_test.dart` (nouveau) ; mis à jour : `test/ui/screens/dashboard/home_screen_test.dart`, `home_period_test.dart`, `home_month_picker_test.dart`, `test/application/dashboard/month_summary_test.dart`, `shown_period_test.dart` (assertions `remaining` / `perDay` / `monthlyAverage` retirées : green peut supprimer ces champs).
- Lancer : `flutter test test/ui/screens/dashboard/home_balance_tile_test.dart` ; `just e2e-file home_balance`
- En échec : 8 nouveaux tests + 5 tests existants mis à jour, tous parce que `Key('home.balance')` n'existe pas encore (tuile absente) :
  - masqué par défaut : libellé, « •••• », icône œil barré — tuile absente
  - toucher affiche 11 532,72 €, retoucher masque — tuile absente
  - filtre Joint : « Solde · Compte joint » et 964,10 € — tuile absente
  - anglais : « Account balance » — tuile absente
  - changement de période (semaine, année, mois passé) garde la tuile et l'état — tuile absente
  - `paused` puis `resumed` re-masque le solde — tuile absente
  - bouton sémantique ≥ 48 dp, « Afficher/Masquer le solde », aucun montant exposé — tuile absente
  - E2E `home_balance_test.dart` : solde masqué puis affiché au toucher — tuile absente
  - mis à jour : `home_screen_test` (carte blanche), `home_period_test` (semaine, année), `home_month_picker_test` (octobre, retour au mois courant) — attendent `home.balance`

## Green

- Fichiers : `lib/application/dashboard/balance_visibility.dart` (nouveau), `lib/ui/screens/dashboard/month_card.dart`, `lib/ui/screens/dashboard/home_screen.dart`, `lib/domain/dashboard/month_summary.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : `MonthCard` devient une carte blanche (anneau `accent`, piste `#EFEFF2`) avec la tuile `home.balance` (bouton sémantique, masqué par défaut) à la place des tuiles reste/par jour/moyenne ; `balanceShownProvider` en mémoire, remis à `false` sur `paused` ; solde lu dans `HomeScreen` (`accountsTotalProvider` / `accountBalanceProvider`) ; `remaining`/`perDay`/`monthlyAverage` et les clés l10n associées supprimés.
- Suite : 836 tests, 4 échoués (baseline 833 réussis) ; les 4 échecs sont dans `home_balance_tile_test.dart` et tiennent à deux défauts du test (voir ci-dessous) ; avec ces deux corrections, copiées dans un fichier temporaire supprimé, les 7 tests passent. Lint propre. Aucun fichier de test modifié.
- Questions ouvertes :
  - `home_balance_tile_test.dart` : les constantes `_total` / `_joint` contiennent des espaces ordinaires alors que `Money.format` produit U+202F (milliers) et U+00A0 (avant €), comme le dit le commentaire du test ; échoue pour « tap shows », « Joint filter », « going to the background ».
  - même fichier, test « semantic button » : `addTearDown(handle.dispose)` s'exécute après la vérification des handles sémantiques ; il faut appeler `handle.dispose()` à la fin du test.
  - E2E `just e2e-file home_balance` et captures `just shot` non lancés.

## Answer

- Carte récap de l'accueil (`MonthCard`) en blanc : texte `ink`, libellés `#66666E`, séparateur `#EFEFF2`, anneau sur piste `#EFEFF2` avec l'arc en `accent`. Les autres `DarkCard` ne changent pas.
- Tuile `home.balance` à la place de « Reste à dépenser » / « Soit par jour » / « Moyenne par mois » : « Solde des comptes » (total) ou « Solde · <compte> », masquée « •••• € » par défaut, bascule au toucher, bouton sémantique ≥ 48 dp sans montant exposé quand masqué.
- `balanceShownProvider` (`lib/application/dashboard/balance_visibility.dart`) : en mémoire, `false` au démarrage et à `AppLifecycleState.paused`.
- `MonthSummary.remaining` / `perDay` / `monthlyAverage` et leurs clés l10n supprimés.
- Corrections orchestrateur : constantes de test avec U+202F / U+00A0 (widget et E2E), `handle.dispose()` en fin de test ; observateur du provider en variable locale (review).
- Vérifié : `just test-summary` 840 réussis (baseline 833) ; `just e2e-summary` 38 réussis ; lint propre ; capture de l'accueil (masqué, affiché) conforme à la maquette. Palette Océan non capturée (l'arc lit `palette.accent`).
- Consider (review, laissés) : choix total / compte et libellé calculés dans `HomeScreen.build` plutôt qu'en `lib/application/` ; couleurs `#66666E` / `#EFEFF2` et « •••• € » en dur.
