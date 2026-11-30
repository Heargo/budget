# Statistiques › Épargne : « Comptes d'épargne » par défaut s'il y en a, encadrés alignés

Status: resolved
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

- [x] Avec un compte d'épargne, à l'ouverture de Statistiques › Épargne : le bouton de l'en-tête affiche « Comptes d'épargne » et le graphique s'intitule « Versé sur l'épargne ».
- [x] Sans compte d'épargne, à l'ouverture de l'onglet : le bouton affiche « Tous les comptes » et le graphique s'intitule « Économies : revenus − dépenses » (pas la carte « Aucun compte d'épargne »).
- [x] Choisir « Tous les comptes », passer sur Évolution puis revenir sur Épargne : « Tous les comptes » est toujours choisi.
- [x] Feuille « Épargne calculée sur » : la première ligne est « Comptes d'épargne », avec le nouveau sous-libellé. Avec un compte d'épargne, c'est elle qui est cochée par défaut ; sans compte d'épargne, c'est « Tous les comptes ».
- [x] À 390 dp, par mois (« Total 12 mois », « Moyenne par mois », « Part des revenus ») et par année (« Total depuis 2024 », « Moyenne par an ») : les trois encadrés ont la même hauteur, et le haut des trois montants est à la même ordonnée.
- [x] Les trois montants ont la même taille de police, que ce soit « 10 % » ou « +12 691 € ». À 320 dp, aucun débordement, et les trois tailles restent égales entre elles.
- [x] E2E (`integration_test/stats_test.dart`) : Statistiques › Épargne s'ouvre sur « Comptes d'épargne » ; par année, les barres et le détail s'affichent.

## Pistes pour les seams

- Écran en test widget (`pumpApp`, `test/helpers/savings_fixtures.dart`), avec les clés existantes `stats.filter`, `stats.filter.savings.<all|savings>` et `stats.savings.tile.<total|average|rate>`. Géométrie : `tester.getRect` des encadrés, et des `Text` de valeur. Taille de police : `tester.widget<Text>` ou `RenderParagraph.textSize`.
- Tests existants qui supposent « Tous les comptes » par défaut : `test/ui/screens/stats/savings_test.dart` (`_pickSavings` et les tests « tous les comptes » sans choix explicite), `test/ui/screens/stats/stats_filter_tabs_test.dart` (feuille d'Épargne et libellé Semantics du bouton), `integration_test/stats_test.dart`. Ils doivent soit choisir « Tous les comptes » explicitement, soit partir du nouveau défaut.

## Baseline

`just test-summary` : +1338 −1. Le seul échec, `test/ui/screens/settings/connect_bank_test.dart` « home alerts 7 days before the end of the access », était déjà rouge avant ce ticket et sort de son périmètre.

## Seams

- **Onglet Épargne en test widget** (`pumpApp`, `test/helpers/savings_fixtures.dart` avec et sans compte d'épargne, surfaces de 390 et 320 dp), par `stats.filter`, `stats.filter.savings.<all|savings>` et `stats.savings.tile.<total|average|rate>`. Attrape : le mode par défaut selon les comptes, le choix explicite qui l'emporte et reste en mémoire d'un onglet à l'autre, l'ordre et les sous-libellés de la feuille, la hauteur égale des encadrés, les montants à la même ordonnée et à la même taille de police, l'absence de débordement à 320 dp. Rate : le rendu au pixel près.
- **E2E `integration_test/stats_test.dart`** (mis à jour) : Statistiques › Épargne s'ouvre sur « Comptes d'épargne », puis par année, barres et détail.

## Red

- Fichiers de test : `test/ui/screens/stats/savings_default_test.dart` (nouveau), `integration_test/stats_test.dart` (mis à jour)
- Lancer : `timeout 120 flutter test test/ui/screens/stats/savings_default_test.dart` ; `just e2e-file stats`
- En échec : 12 tests
  - défaut avec compte d'épargne — le bouton affiche « Tous les comptes », pas « Comptes d'épargne »
  - le défaut suit les comptes — l'ajout d'un compte d'épargne ne fait pas passer l'onglet en « Comptes d'épargne »
  - « Tous les comptes » explicite reste après un autre onglet — le défaut n'est pas « Versé sur l'épargne » (précondition)
  - feuille : « Comptes d'épargne » en premier — elle est encore en second
  - feuille en anglais — le sous-libellé « Only what was paid into your savings accounts » manque
  - encadrés 390 dp par mois et par année — hauteurs, ordonnées des montants et tailles différentes
  - style du montant — `letterSpacing` −0,3 absent (et tabularFigures)
  - zone du libellé — 2 lignes de haut manquantes (30 au lieu de ≥ 38 avant le montant)
  - 320 dp par mois et par année — tailles non communes entre les trois montants
  - E2E Statistiques › Épargne — le bouton ne s'ouvre pas sur « Comptes d'épargne »
- Tests existants adaptés : `test/ui/screens/stats/savings_test.dart` (`_openSavings` choisit « Tous les comptes » explicitement, sauf `all: false` pour la feuille) passe ; `test/ui/screens/stats/stats_filter_tabs_test.dart` part du nouveau défaut et échoue maintenant pour cette raison : « Épargne: sheet "Épargne calculée sur"… » (bouton attendu « Comptes d'épargne ») et « Épargne: the button is announced… » (libellé Semantics) ; `integration_test/stats_test.dart` compte déjà dans la liste.

## Green

- Fichiers : `lib/application/savings.dart`, `lib/ui/screens/stats/savings_tab.dart`, `lib/ui/screens/stats/stats_filter.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : `SavingsView.mode` devient nullable (choix explicite) et `savingsModeProvider` donne le mode effectif (épargne si un compte d'épargne existe, sinon tous). Feuille : « Comptes d'épargne » d'abord, nouveau sous-libellé fr/en. Encadrés : `IntrinsicHeight` + stretch, libellé sur 2 lignes (26 dp), montant en bas 15 w600 tabulaire, −0,3, échelle commune calculée dans un `LayoutBuilder`. Boutons Par mois/Par année en `Flexible` + `FittedBox` (débordement de 5,3 px à 320 dp).
- Suite : +1347 −3 (baseline +1338 −1) ; la commande de Red passe, `just e2e-file stats` passe, lint propre, aucun fichier de test modifié.
- Questions ouvertes : 2 tests existants de `stats_filter_tabs_test.dart` restent rouges et contredisent le ticket, je n'y ai pas touché : « Épargne: sheet "Épargne calculée sur"… » attend encore l'ancien sous-libellé « Ce qui a vraiment été versé sur l'épargne » (ligne 358) ; « English texts » attend un seul « Savings accounts » (ligne 430) alors que le bouton l'affiche aussi avec le nouveau défaut.

## Review

- Verdict : ship
- Must fix : aucun
- Consider (reportés dans `.scratch/FOLLOWUPS.md`) : nombres magiques dans le calcul de l'échelle commune ; hauteur de libellé 26 en dur, qui ne suit pas le facteur de texte ; `TextScaler.linear` approxime un scaler non linéaire ; `TextPainter` créé dans `build`.

## Answer

- **Mode par défaut** : `SavingsView.mode` devient nullable et ne contient plus que le choix explicite. `savingsModeProvider` donne le mode effectif : « Comptes d'épargne » s'il existe un compte de type Épargne, « Tous les comptes » sinon. Un choix fait dans la feuille l'emporte et reste en mémoire le temps de l'écran.
- **Feuille « Épargne calculée sur »** : « Comptes d'épargne » passe en premier, avec un nouveau sous-libellé en fr et en en.
- **Encadrés** :
  - même hauteur pour les trois (`IntrinsicHeight` + stretch) ;
  - zone du libellé de deux lignes ;
  - montant calé en bas, en chiffres tabulaires, espacement −0,3 ;
  - une échelle commune aux trois montants, calculée dans un `LayoutBuilder`, au lieu d'un `FittedBox` par encadré.
- **Hors ticket** : « Par mois » et « Par année » deviennent flexibles, car ils débordaient de 5,3 px à 320 dp. Ce débordement existait avant T06.
- **Tests** : l'étape red a adapté les tests qui supposaient l'ancien défaut. L'orchestrateur a corrigé deux assertions héritées de T05 dans `stats_filter_tabs_test.dart` : le nouveau sous-libellé, et « Savings accounts » cherché dans la ligne de la feuille.
- **Vérifié** :
  - `just test-summary` : +1349 −1, le seul échec étant `connect_bank_test`, déjà rouge en baseline ;
  - `just lint` propre ;
  - `just e2e-summary` : 55/55.
