# Budget mensuel par compte et répartition

Status: resolved
Type: task
Blocked by: G08
UI: oui

Spec: `../spec.md` (Budget mensuel par compte)

## À faire

- Domaine : `Account.monthlyBudget` (`Money?`). Fonction pure `budgetAllocation(accounts, categories)` : total des comptes, total des catégories de dépense actives, écart, état (`unallocated`, `balanced`, `over`), catégories sans budget. Fonction `shownBudget(filter, accounts, categories)` (règle du spec).
- Drift : colonne nullable, migration du schéma (à enchaîner avec G03 / G04). Sauvegarde : `monthlyBudgetCents` sur le compte, absent = aucun.
- Feuille du compte (U06) : champ budget mensuel (saisie de A03, vide = aucun).
- Budget affiché via `shownBudget` : accueil, Évolution, Catégories, Tendance (`stats.dart` ne somme plus directement les catégories).
- Nouvel écran `lib/ui/screens/budget/budget_screen.dart`, depuis Réglages (`Key('settings.budget')`) et la carte noire de Comptes (`Key('accounts.budget')`) :
  - synthèse `Key('budget.summary')` : total comptes, total catégories, jauge, état (`Key('budget.status')`) ;
  - comptes `Key('budget.account.<id>')` et catégories `Key('budget.category.<id>')`, chacune modifiable (feuille de saisie du montant) ;
  - ligne « N catégories sans budget ».
- Libellés fr / en.

## Critères d'acceptation

- [ ] `budgetAllocation` : comptes 2 600 €, catégories 2 450 € → « 150 € non répartis » ; catégories 2 670 € → « Dépassement de 70 € » ; égalité → « Réparti ».
- [ ] Une catégorie archivée ou de revenu ne compte pas.
- [ ] Sans aucun budget de compte, le budget affiché reste la somme des catégories (pas de régression des tests D01 / T01 / T04).
- [ ] Filtre Courant avec un budget de 2 000 € : l'accueil affiche « sur 2 000 € de budget » et le pourcentage en conséquence.
- [ ] Modifier le budget d'une catégorie depuis l'écran Budget met à jour l'état et le budget de la catégorie (Réglages, Statistiques).
- [ ] Un dépassement s'enregistre (avertissement, pas de blocage).
- [ ] Migration et sauvegarde : un compte sans budget reste sans budget ; un budget survit à l'export puis la restauration.
- [ ] E2E : fixer un budget de compte, puis lire l'état de répartition dans l'écran Budget.

## Baseline

`just test-summary` : 770 tests, All tests passed!

## Seams

- **Domaine, données et providers** : fonctions pures `budgetAllocation` et `shownBudget` (`lib/domain/`), dépôt des comptes Drift en mémoire (colonne `monthlyBudget`, migration 7 → 8), codec de sauvegarde (`monthlyBudgetCents`, absent = aucun), et les providers du budget affiché (accueil, statistiques) dans un `ProviderContainer` : attrape les états non réparti / réparti / dépassement, l'exclusion des catégories archivées et de revenu, le repli sur la somme des catégories sans budget de compte, la migration et la sauvegarde ; rate le rendu.
- **Écrans en test widget** (`pumpApp`, `DemoData`) : feuille du compte (champ budget), écran Budget (`budget.summary`, `budget.status`, `budget.account.<id>`, `budget.category.<id>`, catégories sans budget) ouvert depuis `settings.budget` et `accounts.budget`, accueil filtré sur Courant « sur 2 000 € de budget » ; rate l'app complète.
- **E2E `integration_test/`** : fixer un budget de compte, puis lire l'état de répartition dans l'écran Budget.

## Red

- Fichiers de test : `test/domain/budget/budget_allocation_test.dart`, `test/data/account_budget_test.dart`, `test/application/account_budget_test.dart`, `test/ui/screens/budget/budget_screen_test.dart`, `test/ui/screens/accounts/account_budget_field_test.dart`, `test/ui/screens/dashboard/home_account_budget_test.dart`, `integration_test/account_budget_test.dart`, helper `test/helpers/budget_fixtures.dart`
- Lancer : `flutter test <fichier>` pour chaque test ; `just e2e-file account_budget` pour l'E2E
- Symboles attendus : `lib/domain/budget/budget_allocation.dart` avec `budgetAllocation(accounts, categories)` -> `{accountsTotal, categoriesTotal, gap (écart absolu), state (AllocationState.unallocated|balanced|over), withoutBudget (List<Category>)}` et `shownBudget(AccountFilter, accounts, categories)` -> `Money` ; `Account.monthlyBudget` ; colonne SQL `monthly_budget` (schéma 8) ; champ « Budget mensuel » dans la feuille du compte ; clés `settings.budget`, `accounts.budget`, `budget.summary`, `budget.status`, `budget.account.<id>`, `budget.category.<id>` ; feuille de saisie (BottomSheet, un TextField, bouton « Enregistrer ») ; textes « 150 € non répartis », « Réparti », « Dépassement de 70 € », « N catégories sans budget » (pluriel testé avec N=2).
- En échec : 7 fichiers (aucun test ne passe)
  - budget_allocation_test (10 tests) : import `domain/budget/budget_allocation.dart` absent, `Account.monthlyBudget` absent
  - account_budget_test data (2 tests : dépôt + migration 7 → 8) : `Account.monthlyBudget` absent, schéma v8 absent
  - account_budget_test application (6 tests : repli sur catégories, budget filtré, somme des comptes, catégorie archivée, export/restauration, sauvegarde sans champ) : paramètre `monthlyBudget` d'Account absent
  - budget_screen_test (8 tests : synthèse, accès Comptes, listes, sans budget, Réparti, Dépassement enregistré, édition d'un compte, anglais) : écran Budget et clés absents
  - account_budget_field_test (3 tests : champ vide, saisie 2000, prérempli et vidé) : champ budget absent de la feuille
  - home_account_budget_test (3 tests : Courant 2 000 € à 87 %, Joint 2 450 €, sans budget) : `monthlyBudget` absent
  - E2E account_budget_test (1 test) : champ « Budget mensuel » de la feuille compte et `accounts.budget` absents
- Remarque : `monthlyBudget` est un nouveau paramètre nommé optionnel de `Account` ; le test d'export octet pour octet existant (`v1.json`) impose que `monthlyBudgetCents` soit omis pour un compte sans budget.

## Green

- Fichiers : `lib/domain/budget/budget_allocation.dart`, `lib/domain/model/account.dart`, `lib/domain/dashboard/month_summary.dart`, `lib/domain/backup/backup_codec.dart`, `lib/data/db/database.dart` (+ `.g.dart`, `drift_schemas/drift_schema_v8.json`, `test/data/generated_migrations/schema.dart` et `schema_v8.dart`), `lib/data/repositories/drift_account_repository.dart`, `lib/application/{accounts,categories,backup,import,stats}.dart`, `lib/application/dashboard/month_summary.dart`, `lib/ui/screens/budget/budget_screen.dart`, `lib/ui/screens/{accounts/account_sheet,accounts/accounts_screen,settings/settings_screen}.dart`, `lib/ui/shell.dart`, `lib/l10n/app_{fr,en}.arb`
- Changement : `Account.monthlyBudget`, colonne `monthly_budget` (schéma 8, migration `from < 8 && to >= 8`), `monthlyBudgetCents` exporté seulement s'il existe ; `budgetAllocation` / `shownBudget` purs, utilisés par l'accueil, Évolution et Tendance ; champ « Budget mensuel » dans la feuille du compte ; écran Budget (synthèse, comptes, catégories, feuille de saisie) ouvert par callbacks du shell depuis Réglages (`settings.budget`, colonne des catégories) et la carte noire de Comptes (`accounts.budget`, bouton superposé sans changer la hauteur de la carte).
- Suite : 802 réussis, 0 échoué (baseline 770, tous verts) ; E2E `account_budget` vert ; lint propre.
- Questions ouvertes : aucune

## Review

- Verdict : ship (après correction du chevauchement du bouton `accounts.budget` sur le total de la carte noire).
- Catégories : l'onglet n'affiche que le budget de chaque catégorie, pas de budget total ; il n'a pas à passer par `shownBudget` (le ticket le citait par erreur).

## Answer

- Domaine : `Account.monthlyBudget` ; fonctions pures `budgetAllocation` (totaux comptes / catégories de dépense actives, écart, état `unallocated | balanced | over`, catégories sans budget) et `shownBudget` (`lib/domain/budget/budget_allocation.dart`).
- Drift : colonne nullable `monthly_budget`, schéma 8 (`addColumn`). Sauvegarde : `monthlyBudgetCents` écrit seulement s'il existe, absent = aucun.
- Budget affiché par `shownBudget` sur l'accueil, Évolution et Tendance ; sans budget de compte, repli sur la somme des catégories.
- Feuille du compte : champ « Budget mensuel ». Écran Budget (synthèse, état, comptes, catégories modifiables, « N catégories sans budget ») ouvert depuis Réglages (`settings.budget`) et la carte noire de Comptes (`accounts.budget`), par callbacks du shell. Un dépassement s'enregistre avec un avertissement.
- Vérifié : 802 tests verts (baseline 770), `just lint` propre, `just e2e-file account_budget`.
