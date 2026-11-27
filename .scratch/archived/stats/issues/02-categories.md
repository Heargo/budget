# Statistiques : onglet Catégories

Status: resolved
Type: task
Blocked by: T01
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [x] Domaine : parts par catégorie (somme 100 %), écart au mois précédent en % arrondi.
- [x] Une catégorie sans budget affiche « Pas de budget ».
- [x] « Tout voir » de l'accueil ouvre cet onglet.
- [x] E2E : onglet Catégories → « Logement » est en tête.

## Baseline

`just test-summary` (develop, après T01) : 255 passed, 0 failed. `just e2e-summary` : 11 passed (67 s).

## Seams

- **Fonctions pures de `lib/domain/stats/`** (parts par catégorie, écart au mois précédent ; `today` en paramètre) : attrape la somme des parts = 100 %, le tri par montant, l'écart arrondi en %, l'absence de budget ; rate l'UI.
- **Écran Statistiques, onglet Catégories** en test widget (`pumpApp`, démo, `Clock` fixe au 27 nov. ; base `seedDemoWithHistory` si l'écart au mois précédent l'exige) : attrape le donut + légende, la liste (nom, pastille d'écart, montant, « Budget X · reste Y » ou « Pas de budget »), « Tout voir » de l'accueil qui ouvre cet onglet ; rate le rendu exact du donut.
- **E2E `integration_test/stats_categories_test.dart`** : onglet Catégories → « Logement » en tête.

## Red

- Fichiers de test : `test/domain/stats/categories_test.dart`, `test/ui/screens/stats/categories_test.dart`, `integration_test/stats_categories_test.dart`
- Lancer : `export PATH=$HOME/.local/share/flutter/bin:$PATH; flutter test test/domain/stats/categories_test.dart test/ui/screens/stats/categories_test.dart` ; `just e2e-file stats_categories`
- Contrat inventé : `lib/domain/stats/category_breakdown.dart` : `List<CategorySpending> categoryBreakdown(List<Transaction>, List<Category>, DateTime today)` (champs `category`, `spent` Money, `share` int, `vsPreviousMonth` int?; trié par montant décroissant, parts en plus fort reste = somme 100, dépenses du mois hors revenus/virements). Clés UI : `stats.categories.donut`, `.legend`, `.row.<categoryId>`, `.delta.<categoryId>` ; texte « Budget X · reste Y » / « Pas de budget ».
- En échec : 13 tests
  - domaine (6 tests : tri + parts, somme 100, exclusions revenus/virements/autres mois, écart +11 / -38, écart null sans mois précédent, catégorie sans budget) — `category_breakdown.dart` et `categoryBreakdown` n'existent pas (erreur de compilation)
  - widget (6 tests : donut + légende, liste Logement avant Courses, « Budget 900,00 € · reste 10,00 € », « Pas de budget », pastille +11 %, « Tout voir » ouvre l'onglet) — l'onglet « Catégories » n'existe pas
  - E2E (1 test : Catégories → Logement en tête) — l'onglet « Catégories » n'existe pas

## Green

- Fichiers : `lib/domain/stats/category_breakdown.dart`, `lib/application/navigation.dart`, `lib/application/stats.dart`, `lib/ui/screens/stats/categories_tab.dart`, `lib/ui/screens/stats/stats_screen.dart`, `lib/ui/screens/dashboard/home_screen.dart`, `lib/ui/shell.dart`, `lib/l10n/app_{fr,en}.arb`
- Changement : `categoryBreakdown` (domaine, parts au plus fort reste, écart arrondi) exposé par `categoryBreakdownProvider` ; onglet Catégories (donut fl_chart, légende, lignes avec pastille d'écart et « Budget X · reste Y » / « Pas de budget ») ; l'onglet principal et l'onglet Statistiques passent dans des providers (`mainTabProvider`, `statsTabProvider`) pour que « Tout voir » ouvre Catégories.
- Suite : 267 réussis, 0 échoué (baseline 255) ; lint propre ; E2E `stats_categories` 1/1 ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Review

Verdict : ship. Must fix : aucun. Consider (non traités) : `statsTabProvider` en `int` avec `select(1)` (un `enum StatsTab` serait plus sûr, à faire avec T03) ; reste du budget et signe de l'écart calculés dans l'UI ; dépenses d'une catégorie absente de la liste ignorées (non testé) ; récupération des transactions filtrées dupliquée avec `evolutionProvider`.

## Answer

- Domaine : `categoryBreakdown` (`lib/domain/stats/category_breakdown.dart`) : dépenses du mois par catégorie, triées, parts au plus fort reste (somme 100), écart au mois précédent arrondi (null sans mois précédent).
- Application : `categoryBreakdownProvider` ; onglets principal et Statistiques dans des providers (`mainTabProvider`, `statsTabProvider`, `lib/application/navigation.dart`) pour que « Tout voir » de l'accueil ouvre Catégories.
- UI : onglet Catégories (donut `fl_chart`, légende en %, lignes avec pastille d'écart, montant, barre vs budget, « Budget X · reste Y » ou « Pas de budget »).
- Vérifié : 267 passed (baseline 255), `just lint` propre, `just e2e-summary` 12/12 en 79 s (headless).
