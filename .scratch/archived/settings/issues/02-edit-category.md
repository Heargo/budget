# Modifier ou archiver une catégorie

Status: resolved
Type: task
Blocked by: R01
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [x] Modifier le budget de Courses (650 → 700,50 €) met à jour la carte de l'accueil.
- [x] Changer le type d'une catégorie qui a des opérations est refusé avec un message.
- [x] Archiver une catégorie la retire de la grille d'Ajout mais garde ses opérations et ses statistiques.
- [x] E2E : modifier le nom d'une catégorie depuis Réglages.

## Baseline

`just test-summary` (develop, après R01) : 291 passed, 0 failed. `just e2e-summary` : 15 passed (102 s).

## Seams

- **Cas d'usage `updateCategory` / `archiveCategory`** de `lib/application/` dans un `ProviderContainer` (base démo en mémoire) : attrape le budget de Courses 650 → 700,50 €, le changement de type refusé (`BudgetError`, sans écriture) pour une catégorie qui a des opérations, l'archivage qui garde les opérations et les statistiques mais retire la catégorie de la liste de saisie ; rate l'UI.
- **Réglages → toucher une pastille → feuille Nouvelle catégorie en modification** en test widget (`pumpApp`, démo) : attrape le préremplissage, la modification du budget reflétée sur la carte de l'accueil, le message de refus du changement de type, « Archiver » qui retire la catégorie de la grille de l'écran Ajout ; rate l'app complète.
- **E2E `integration_test/edit_category_test.dart`** : Réglages → modifier le nom d'une catégorie.

## Red

- Fichiers de test : `test/application/edit_category_test.dart`, `test/ui/screens/settings/edit_category_test.dart`, `integration_test/edit_category_test.dart`
- Lancer : `timeout 120 flutter test test/application/edit_category_test.dart test/ui/screens/settings/edit_category_test.dart` ; `just e2e-file edit_category`
- En échec : 10 tests (5 cas d'usage, 4 widget, 1 E2E)
  - application : les 5 tests (budget 650 → 700,50 ; renommage ; type refusé avec `BudgetError` sans écriture ; type changeable sans opérations ; archivage) — le fichier ne compile pas : `updateCategory` et `archiveCategory` n'existent pas dans `lib/application/categories.dart`
  - widget « touching Courses opens the sheet prefilled » — toucher la pastille (`byTooltip('Courses')`) n'ouvre rien : pas de champ Nom prérempli (« Courses ») ni Budget (« 650,00 »), pas de bouton « Archiver »
  - widget « budget 650 -> 700,50 shows on the home card » — la feuille ne s'ouvre pas ; attendu ensuite « sur 2 500,50 € de budget » sur l'accueil
  - widget « changing the type of Courses is refused with a message » — la feuille ne s'ouvre pas ; attendu : SnackBar et type resté `expense`
  - widget « Archiver removes Courses from the Ajout grid » — pas de bouton « Archiver » ; attendu : `archived` vrai et Courses absente de la grille d'Ajout
  - E2E « Réglages → Courses → renommer en Épicerie » — la pastille n'ouvre pas la feuille de modification
- Symboles supposés : `updateCategory(Ref, {id, type, name, iconId, colorRef, monthlyBudget})`, `archiveCategory(Ref, id)` ; bouton « Enregistrer » (`saveButton`) et « Archiver » dans la feuille en modification ; refus du type = `BudgetError` (nouveau sous-type) + SnackBar.

## Green

- Fichiers : `lib/application/categories.dart`, `lib/domain/budget_error.dart`, `lib/domain/category_repository.dart`, `lib/domain/transaction_repository.dart`, `lib/data/repositories/drift_category_repository.dart`, `lib/data/repositories/drift_transaction_repository.dart`, `lib/ui/widgets/new_category_sheet.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `updateCategory` / `archiveCategory` (refus du type = `CategoryTypeLocked`, sous-type de `BudgetError`, sans écriture) via deux lectures ponctuelles ajoutées aux dépôts (`CategoryRepository.getById`, `TransactionRepository.hasCategory`). La feuille « catégorie » accepte une catégorie à modifier (préremplie, « Enregistrer », « Archiver », SnackBar de refus) ; boutons épinglés sous la zone défilante ; les pastilles de Réglages l'ouvrent.
- Suite : 298 réussis / 2 échoués (baseline 291 + 9 nouveaux sur 11 ; E2E edit_category vert). `just lint` échoue seulement sur le formatage de `test/application/edit_category_test.dart` (fichier de test, non touché).
- Questions ouvertes :
  - `test/ui/screens/settings/edit_category_test.dart:46` : « sur 2 500,50 € de budget » est écrit avec des espaces simples ; l'app (comme `home_screen_test.dart:52`) produit U+202F après le chiffre des milliers et U+00A0 avant « € » (`sur 2<U+202F>450<U+00A0>€`). Le test est faux : à corriger côté test.
  - `test/application/edit_category_test.dart:119` : `container.read(categoriesProvider.future)` sans `container.listen` ne se résout jamais (un StreamProvider non écouté n'émet pas, cf. `valueOrFirst`) ; `create_category_test.dart` écoute d'abord. Ajouter `container.listen(categoriesProvider, (_, _) {})` avant la lecture, ou lire via le dépôt.
  - Le fichier de test application n'est pas formaté (`dart format`) : fait échouer `just lint`.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - `lib/application/categories.dart:75-98` — `archiveCategory` recopie tous les champs de `Category` ; un `copyWith` sur `Category` éviterait la duplication (aussi dans `updateCategory`).
  - `lib/ui/screens/settings/settings_screen.dart:348` — une catégorie archivée reste affichée dans Réglages et rouvre la feuille avec « Archiver » ; pas de désarchivage (hors ticket, à prévoir).
  - `lib/ui/widgets/new_category_sheet.dart:100-130` — `_create` sert aussi à la modification (nom, `_creating`) ; `_save` serait plus clair. Le widget `_NewCategorySheet` fait désormais aussi l'édition.
  - `test/ui/screens/settings/edit_category_test.dart` — le test du refus de type vérifie le SnackBar mais pas son texte ; `getById`/`hasCategory` ne sont pas testés directement (couverts via les cas d'usage).
- Justification des ajouts : `CategoryRepository.getById` et `TransactionRepository.hasCategory` sont nécessaires (aucune lecture ponctuelle existante) ; légers, derrière interfaces, implémentés dans `lib/data/`, aucun autre implémenteur à mettre à jour.

## Answer

- Application : `updateCategory` (refus du changement de type avec `CategoryTypeLocked`, sans écriture, si la catégorie a des opérations) et `archiveCategory` (`lib/application/categories.dart`) ; lectures ponctuelles `CategoryRepository.getById` et `TransactionRepository.hasCategory`.
- UI : toucher une pastille de Réglages ouvre la feuille de catégorie en modification (préremplie, « Enregistrer », « Archiver », SnackBar de refus) ; boutons épinglés sous la zone défilante.
- Orchestrateur, tests rouges corrigés : id `'groceries'` → `'cat-groceries'` (id réel de la démo) ; montant attendu avec les espaces réels (U+202F, U+00A0) ; `container.listen(categoriesProvider, …)` avant `.future` ; `dart format`.
- Vérifié : 300 passed (baseline 291), `just lint` propre, `just e2e-summary` 16/16 en 107 s. Consider reportés dans `.scratch/FOLLOWUPS.md` (dont l'absence de désarchivage).
