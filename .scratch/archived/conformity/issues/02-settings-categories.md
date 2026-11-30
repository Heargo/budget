# Conformité : liste des catégories des réglages

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md`. Maquette : bloc `RÉGLAGES`, section « Catégories » (`?screen=settings`). Code : `lib/ui/screens/settings/settings_screen.dart`.

## Écarts constatés

- L'app montre les catégories sur une **ligne qui défile** (cercle 44 + nom), coupée à droite (« Trans », « A ») : on ne voit pas toutes les catégories. La maquette les montre **toutes, en puces qui passent à la ligne** (`Wrap`, espacement 6) : puce hauteur 32, rayon 16, fond = ton de la catégorie, petite icône 14 dans la puce puis le nom (12, 500).
- Une seule carte blanche « Catégories » (rayon 24) contient les deux groupes « Dépenses · N » et « Revenus · N », au lieu de deux cartes séparées.
- En-tête de groupe : « Dépenses · 8 » (12, 600) à gauche, bouton « + Ajouter » à droite en pilule `p.soft` (hauteur 32, texte 12, 600) au lieu d'un lien texte gris. « Réorganiser » (G11) reste, à gauche de « + Ajouter », dans le même style de pilule mais fond transparent avec contour `#D5D5DB`.
- Pas de puce « + » en fin de liste (l'ajout passe par « + Ajouter »).
- « Répartition du budget » (`settings.budget`) : la maquette le place dans « Comptes et budget » comme ligne « Budget mensuel » avec sous-titre « 2 600 € / mois · 150 € non répartis » (somme des budgets des comptes, non réparti) et chevron. Le déplacer là, garder la clé `settings.budget`.
- Toucher une puce ouvre toujours la modification de la catégorie (R02) ; une catégorie archivée n'apparaît pas.

## Critères d'acceptation

- [x] Avec `DemoData`, les 8 catégories de dépense et les 3 de revenu sont toutes visibles à 390 dp sans défilement horizontal, en puces (ton de la catégorie, icône, nom).
- [x] Une carte « Catégories » avec deux groupes ; « + Ajouter » en pilule (`settings.addCategory.expense` / `.income` gardées) ; « Réorganiser » (`settings.reorder.*`) garde son comportement.
- [x] Toucher une puce ouvre la feuille de modification de cette catégorie.
- [x] La ligne `settings.budget` est dans « Comptes et budget », titre « Budget mensuel », sous-titre avec le total des budgets des comptes et le non réparti.
- [x] Les tests existants des réglages passent (textes et clés gardés) ; E2E : la suite passe.

## Baseline

`flutter test` : 1155 tests attendus verts (1144 + 11 de C01).

## Seams

- **Écran Réglages en test widget** (`pumpApp`, `DemoData`, vue 390 dp de large) par les textes, les clés `settings.addCategory.*`, `settings.reorder.*`, `settings.budget` et une clé par puce (`settings.category.<id>`) : attrape toutes les catégories visibles sans défilement horizontal (puces dans un `Wrap`, ton de la catégorie), une seule carte avec deux groupes, « + Ajouter » et « Réorganiser » en pilule, la puce qui ouvre la modification, la ligne Budget mensuel déplacée dans « Comptes et budget » avec son sous-titre ; rate le rendu exact.
- **E2E `integration_test/edit_category_test.dart`** (existant, à garder vert ; adapter seulement s'il dépend de l'ancienne liste) : toucher une puce de catégorie ouvre sa modification.

## Red

- Fichiers de test : `test/ui/screens/settings/category_chips_test.dart` (E2E `integration_test/edit_category_test.dart` inchangé : il touche `byTooltip('Courses')`, la puce doit garder le `Tooltip` du nom)
- Lancer : `timeout 120 flutter test test/ui/screens/settings/category_chips_test.dart`
- En échec : 8 tests sur 9 (le 9e, « Réorganiser still opens the reorder list », est un garde de non-régression qui passe déjà)
  - toutes les catégories en puces dans un `Wrap` à 390 dp — clés `settings.category.<id>` absentes
  - puce de 32 dp au ton de la catégorie — clés absentes
  - une carte, deux groupes — clés de puce absentes (carte partagée)
  - « + Ajouter » pilule 32 dp `p.soft`, sans puce « + » — bouton encore un TextButton 48 dp
  - « Réorganiser » pilule 32 dp transparente contour #D5D5DB, à gauche de « + Ajouter » — idem
  - toucher une puce ouvre la modification — clé de puce absente
  - catégorie archivée sans puce — clé `settings.category.cat-health` absente
  - Budget mensuel dans « Comptes et budget » avec « 2 600 € / mois · 150 € non répartis » — ligne encore dans les catégories, titre « Répartition du budget »

## Green

- Fichiers : `lib/ui/screens/settings/settings_screen.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ `app_localizations*.dart` générés)
- Changement : puces `_CategoryChip` (32 dp, ton, icône 14, `Tooltip`, clé `settings.category.<id>`) dans un `Wrap` ; une seule carte Catégories à deux groupes ; pilules `_Pill` (« + Ajouter » `p.soft`, « Réorganiser » transparente contour `p.outline`) ; ligne `_BudgetRow` (« Budget mensuel », total des budgets de comptes et non réparti via `budgetAllocation`, chevron) dans « Comptes et budget ». Nouvelle clé `settingsBudgetSummary`. En écran large, colonnes réordonnées (Catégories en tête à gauche) pour garder les boutons atteignables dans les tests existants à 800x600.
- Suite : 1164 réussis, 0 échoué (`flutter test`) ; lint propre ; E2E `edit_category` vert ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - `lib/ui/screens/settings/settings_screen.dart` (mise en page large) : Palette passe en colonne droite et Catégories en tête à gauche, ordre non demandé. Acceptable : changement minimal, la maquette est mono-colonne, et l'ordre mobile suit désormais la maquette (Palette, Comptes et budget, Catégories, Synchro, Données). Le noter dans le commit.
  - `settings_screen.dart` (import) : `application/categories.dart` n'est plus filtré par `show` ; remettre `show` si le fichier exporte beaucoup de noms.
  - `settings_screen.dart` (`_BudgetRow`) : `onTap: onOpenBudget!` ; passer la valeur locale non nulle plutôt que `!`.
  - Pilules 32 dp (< 48 dp des règles) : imposé par la maquette, mais le toucher reste serré.
- Vérifié : `test/ui/screens/settings` 105 verts ; `account_budget_test.dart` 3 passages verts (instabilité non reproduite) ; clés ARB dans fr et en, aucun secret.

## Answer

- Catégories des réglages en puces (`Wrap`, 32 dp, ton de la catégorie, icône 14, `Tooltip` du nom, clé `settings.category.<id>`), toutes visibles à 390 dp ; une seule carte « Catégories » avec les groupes Dépenses et Revenus.
- « + Ajouter » en pilule `soft`, « Réorganiser » (G11) en pilule contour `outline` ; plus de puce « + ».
- Ligne `settings.budget` renommée « Budget mensuel » et déplacée dans « Comptes et budget », sous-titre « <total des budgets des comptes> / mois · <non réparti> ».
- Ordre des sections sur téléphone comme la maquette (Palette, Comptes et budget, Catégories, Synchronisation, Données) ; sur grand écran (>= 600 dp), colonnes réordonnées (Catégories et Comptes et budget à gauche) pour que tout tienne en 800x600.
- Vérifié : suite complète 1164 verts (un échec isolé de `account_budget_test.dart` non reproduit en 3 passages) ; `just lint` propre ; `just e2e-file edit_category` vert.
