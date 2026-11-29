# Conformité : écran Budget mensuel

Status: claimed
Type: task
Blocked by: C02
UI: oui

Spec : `../spec.md`. Maquette : bloc `BUDGET` (`?screen=budget`). Code : `lib/ui/screens/budget/budget_screen.dart`, `DemoData`.

## Écarts constatés

- En-tête : la maquette a un bouton retour rond 44 (fond blanc, chevron) puis le titre « Budget mensuel » (gros titre sur deux lignes) en dessous ; l'app a une flèche Material et « Budget » sur la même ligne.
- Carte récapitulative : la maquette affiche « Budget des comptes » et le total en gros (`2 600 €`), une pastille de statut en haut à droite (« 150 € non répartis » sur `a2`, « Réparti », ou « Dépassement de X € » rouge `#B42318` texte blanc), une jauge (piste `line`, remplissage `a2`, ou rouge en dépassement) puis « Catégories 2 450 € » à gauche et « Non réparti 150 € » à droite (11, `#66666E`). L'app a deux lignes « Budgets des comptes / Budgets des catégories » et une pastille sous la jauge.
- Comptes : la maquette met les comptes dans **une** carte blanche (rayon 24, lignes séparées par un filet), avec icône banque dans un cercle au ton du compte, nom, « dépensé ce mois 1 732 € » ou « Sans budget », et un **stepper** `−` / montant / `+` (boutons ronds 36 sur `p.bg`, pas de 50 €, plancher 0 ; « – » quand 0). L'app a une carte par compte et « Pas de budget » sans stepper. Toucher le montant ouvre toujours la saisie au clavier.
- Catégories de dépense : titre de section avec le total à droite (« 2 450 € ») ; une carte blanche, lignes triées par budget décroissant ; chaque ligne : icône dans un cercle au ton, nom, « 37 % du total · dépensé 890 € », stepper `−` / montant / `+` (pas de 10 €), et dessous une jauge fine (hauteur 4, piste `line`, remplissage `ink`, rouge si dépassé) dépensé / budget. L'app : une carte par catégorie, montant seul.
- Note de fin (11, `#55555D`) : « Les catégories sont communes à tous les comptes : leur total se compare à la somme des budgets des comptes. Un dépassement est signalé, pas bloqué. »
- `DemoData` n'a aucun budget de compte, d'où « 0 € » et « Dépassement de 2 450 € » : lui donner les budgets de la maquette (Compte courant 2 000 €, Compte joint 600 €, Livret A sans budget). Mettre à jour les tests qui dépendaient de l'absence de budget de compte.

## Critères d'acceptation

- [ ] `DemoData` : récapitulatif « 2 600 € », pastille « 150 € non répartis », « Catégories 2 450 € », « Non réparti 150 € ».
- [ ] Comptes dans une carte, avec « dépensé ce mois » et stepper ; `+` sur Compte courant passe à 2 050 € et le non réparti à 200 € (persisté) ; `−` à 0 affiche « Sans budget ».
- [ ] Catégories triées par budget décroissant, avec part du total, dépensé, stepper (pas de 10 €) et jauge ; dépasser le total des comptes fait passer la pastille en « Dépassement de X € » rouge.
- [ ] Toucher un montant ouvre toujours la saisie au clavier (G09).
- [ ] Clés `budget.*` gardées ; les tests G09 passent (adaptés aux nouveaux chiffres de `DemoData` s'il le faut) ; E2E : la suite passe.

## Baseline

`flutter test` : 1164 tests, All tests passed! (après C02)

## Seams

- **`DemoData`** (base Drift en mémoire) : budgets des comptes Compte courant 2 000 €, Compte joint 600 €, Livret A sans budget ; attrape la donnée de démo ; rate l'écran.
- **Écran Budget en test widget** (`pumpApp`, `DemoData`) par les clés `budget.*`, les textes et les boutons `−` / `+` (clés `budget.account.<id>.dec|inc`, `budget.category.<id>.dec|inc`), puis lecture du dépôt : attrape récapitulatif (total, pastille de statut, « Catégories … », « Non réparti … »), carte des comptes avec « dépensé ce mois » et stepper (pas de 50 €, plancher 0, « Sans budget »), catégories triées par budget décroissant avec part, dépensé, stepper (pas de 10 €) et jauge, dépassement en rouge, saisie au clavier au toucher du montant, note ; rate le rendu exact.
- **E2E `integration_test/account_budget_test.dart`** (existant, complété) : `+` sur Compte courant met à jour le non réparti.

## Red

## Green

## Review

## Answer
