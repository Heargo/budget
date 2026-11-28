# Budget mensuel par compte et répartition

Status: ready-for-agent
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
