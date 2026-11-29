# Conformité : liste des catégories des réglages

Status: claimed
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

- [ ] Avec `DemoData`, les 8 catégories de dépense et les 3 de revenu sont toutes visibles à 390 dp sans défilement horizontal, en puces (ton de la catégorie, icône, nom).
- [ ] Une carte « Catégories » avec deux groupes ; « + Ajouter » en pilule (`settings.addCategory.expense` / `.income` gardées) ; « Réorganiser » (`settings.reorder.*`) garde son comportement.
- [ ] Toucher une puce ouvre la feuille de modification de cette catégorie.
- [ ] La ligne `settings.budget` est dans « Comptes et budget », titre « Budget mensuel », sous-titre avec le total des budgets des comptes et le non réparti.
- [ ] Les tests existants des réglages passent (textes et clés gardés) ; E2E : la suite passe.

## Baseline

`flutter test` : 1155 tests attendus verts (1144 + 11 de C01).

## Seams

- **Écran Réglages en test widget** (`pumpApp`, `DemoData`, vue 390 dp de large) par les textes, les clés `settings.addCategory.*`, `settings.reorder.*`, `settings.budget` et une clé par puce (`settings.category.<id>`) : attrape toutes les catégories visibles sans défilement horizontal (puces dans un `Wrap`, ton de la catégorie), une seule carte avec deux groupes, « + Ajouter » et « Réorganiser » en pilule, la puce qui ouvre la modification, la ligne Budget mensuel déplacée dans « Comptes et budget » avec son sous-titre ; rate le rendu exact.
- **E2E `integration_test/edit_category_test.dart`** (existant, à garder vert ; adapter seulement s'il dépend de l'ancienne liste) : toucher une puce de catégorie ouvre sa modification.

## Red

## Green

## Review

## Answer
