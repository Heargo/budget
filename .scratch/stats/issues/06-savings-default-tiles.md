# Statistiques › Épargne : « Comptes d'épargne » par défaut s'il y en a, encadrés alignés

Status: claimed
Type: task
Blocked by: T05
UI: oui

Maquette : Statistiques › Épargne (`docs/product/maquette/index.html`, bloc `tab.save` et feuille `FILTRE DES STATISTIQUES`). Code : `lib/application/savings.dart`, `lib/ui/screens/stats/savings_tab.dart`, `lib/ui/screens/stats/stats_filter.dart`.

## Pourquoi

Retours d'usage après T05 :

- On ouvre l'onglet Épargne surtout pour voir ce qu'on a mis de côté sur ses comptes d'épargne. Or il s'ouvre sur « Tous les comptes ».
- Les trois encadrés sous le graphique n'ont pas le même format. Le libellé « Moyenne par mois » passe sur deux lignes et descend son montant, alors que les deux autres restent hauts. Un grand montant est réduit par `FittedBox` et n'a donc plus la taille des autres.

## À faire

- **Mode par défaut** : sans choix explicite, le mode vaut `SavingsMode.savings` s'il existe au moins un compte de type Épargne, et `SavingsMode.all` sinon. Le mode suit donc les comptes : marquer un premier compte comme Épargne fait passer l'onglet en « Comptes d'épargne » tant que l'utilisateur n'a rien choisi. Un choix explicite dans la feuille l'emporte, et reste en mémoire le temps de l'écran, comme aujourd'hui.
- **Feuille « Épargne calculée sur »** : « Comptes d'épargne » passe en premier, « Tous les comptes » en second. Nouveau sous-libellé de « Comptes d'épargne » : « Seulement ce qui a été versé sur vos comptes d'épargne » (en : « Only what was paid into your savings accounts »). Le sous-libellé de « Tous les comptes » ne change pas.
- **Encadrés (`_Tile`)** : même format pour les trois.
  - Tous ont la hauteur du plus haut (`IntrinsicHeight` + `CrossAxisAlignment.stretch`, ou équivalent).
  - La zone du libellé a toujours deux lignes de haut (10, hauteur de ligne 13), même quand le libellé tient sur une seule.
  - Le montant est calé en bas de l'encadré, donc les trois montants sont sur la même ligne.
  - Montant en 15 w600, chiffres à chasse fixe (`FontFeature.tabularFigures()`), espacement des lettres −0,3.
  - Les trois montants ont toujours la même taille de police. Si l'un ne tient pas dans la largeur, les trois sont réduits ensemble (une seule échelle commune), plutôt que chacun par son propre `FittedBox`.

## Critères d'acceptation

- [ ] Avec un compte d'épargne, à l'ouverture de Statistiques › Épargne : le bouton de l'en-tête affiche « Comptes d'épargne » et le graphique s'intitule « Versé sur l'épargne ».
- [ ] Sans compte d'épargne, à l'ouverture de l'onglet : le bouton affiche « Tous les comptes » et le graphique s'intitule « Économies : revenus − dépenses » (pas la carte « Aucun compte d'épargne »).
- [ ] Choisir « Tous les comptes », passer sur Évolution puis revenir sur Épargne : « Tous les comptes » est toujours choisi.
- [ ] Feuille « Épargne calculée sur » : la première ligne est « Comptes d'épargne », avec le nouveau sous-libellé. Avec un compte d'épargne, c'est elle qui est cochée par défaut ; sans compte d'épargne, c'est « Tous les comptes ».
- [ ] À 390 dp, par mois (« Total 12 mois », « Moyenne par mois », « Part des revenus ») et par année (« Total depuis 2024 », « Moyenne par an ») : les trois encadrés ont la même hauteur, et le haut des trois montants est à la même ordonnée.
- [ ] Les trois montants ont la même taille de police, que ce soit « 10 % » ou « +12 691 € ». À 320 dp, aucun débordement, et les trois tailles restent égales entre elles.
- [ ] E2E (`integration_test/stats_test.dart`) : Statistiques › Épargne s'ouvre sur « Comptes d'épargne » ; par année, les barres et le détail s'affichent.

## Pistes pour les seams

- Écran en test widget (`pumpApp`, `test/helpers/savings_fixtures.dart`), avec les clés existantes `stats.filter`, `stats.filter.savings.<all|savings>` et `stats.savings.tile.<total|average|rate>`. Géométrie : `tester.getRect` des encadrés, et des `Text` de valeur. Taille de police : `tester.widget<Text>` ou `RenderParagraph.textSize`.
- Tests existants qui supposent « Tous les comptes » par défaut : `test/ui/screens/stats/savings_test.dart` (`_pickSavings` et les tests « tous les comptes » sans choix explicite), `test/ui/screens/stats/stats_filter_tabs_test.dart` (feuille d'Épargne et libellé Semantics du bouton), `integration_test/stats_test.dart`. Ils doivent soit choisir « Tous les comptes » explicitement, soit partir du nouveau défaut.

## Baseline

`just test-summary` : +1338 −1. Le seul échec, `test/ui/screens/settings/connect_bank_test.dart` « home alerts 7 days before the end of the access », était déjà rouge avant ce ticket et sort de son périmètre.

## Seams

- **Onglet Épargne en test widget** (`pumpApp`, `test/helpers/savings_fixtures.dart` avec et sans compte d'épargne, surfaces de 390 et 320 dp), par `stats.filter`, `stats.filter.savings.<all|savings>` et `stats.savings.tile.<total|average|rate>`. Attrape : le mode par défaut selon les comptes, le choix explicite qui l'emporte et reste en mémoire d'un onglet à l'autre, l'ordre et les sous-libellés de la feuille, la hauteur égale des encadrés, les montants à la même ordonnée et à la même taille de police, l'absence de débordement à 320 dp. Rate : le rendu au pixel près.
- **E2E `integration_test/stats_test.dart`** (mis à jour) : Statistiques › Épargne s'ouvre sur « Comptes d'épargne », puis par année, barres et détail.
