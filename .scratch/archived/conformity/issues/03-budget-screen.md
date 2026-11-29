# Conformité : écran Budget mensuel

Status: resolved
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
- `DemoData` n'a aucun budget de compte, d'où « 0 € » et « Dépassement de 2 450 € ». **Reporté** (décision 2026-11-29) : lui donner les budgets de la maquette change le budget affiché à l'accueil et dans les statistiques et ~10 tests existants. Les tests de ce ticket posent eux-mêmes les budgets (Courant 2 000 €, Joint 600 €). Voir `.scratch/FOLLOWUPS.md`.

## Critères d'acceptation

- [x] Budgets Courant 2 000 € et Joint 600 € posés : récapitulatif « 2 600 € », pastille « 150 € non répartis », « Catégories 2 450 € », « Non réparti 150 € ».
- [x] Comptes dans une carte, avec « dépensé ce mois » et stepper ; `+` sur Compte courant passe à 2 050 € et le non réparti à 200 € (persisté) ; `−` à 0 affiche « Sans budget ».
- [x] Catégories triées par budget décroissant, avec part du total, dépensé, stepper (pas de 10 €) et jauge ; dépasser le total des comptes fait passer la pastille en « Dépassement de X € » rouge.
- [x] Toucher un montant ouvre toujours la saisie au clavier (G09).
- [x] Clés `budget.*` gardées ; les tests G09 passent (adaptés aux nouveaux chiffres de `DemoData` s'il le faut) ; E2E : la suite passe.

## Baseline

`flutter test` : 1164 tests, All tests passed! (après C02)

## Seams

- **Écran Budget en test widget** (`pumpApp`, `DemoData`) par les clés `budget.*`, les textes et les boutons `−` / `+` (clés `budget.account.<id>.dec|inc`, `budget.category.<id>.dec|inc`), puis lecture du dépôt : attrape récapitulatif (total, pastille de statut, « Catégories … », « Non réparti … »), carte des comptes avec « dépensé ce mois » et stepper (pas de 50 €, plancher 0, « Sans budget »), catégories triées par budget décroissant avec part, dépensé, stepper (pas de 10 €) et jauge, dépassement en rouge, saisie au clavier au toucher du montant, note ; rate le rendu exact.
- **E2E `integration_test/account_budget_test.dart`** (existant, complété) : `+` sur Compte courant met à jour le non réparti.

## Red

DemoData sans budget de compte : reporté (décision orchestrateur). Les tests posent eux-mêmes Courant 2 000 €, Joint 600 €, Livret A aucun via `test/helpers/budget_fixtures.dart`.

- Fichiers de test : `test/ui/screens/budget/budget_conformity_test.dart` (nouveau, 12 tests), `integration_test/account_budget_test.dart` (parcours remplacé : `+` sur Compte courant)
- Lancer : `timeout 120 flutter test test/ui/screens/budget/budget_conformity_test.dart` ; `just e2e-file account_budget`
- En échec : 11 tests + 1 E2E (le test « saisie au clavier au toucher du montant » passe déjà : comportement G09 existant, garde-fou)
  - en-tête : bouton retour 44 — 48 aujourd'hui
  - récapitulatif — « Budget des comptes », « Catégories … », « Non réparti … » absents
  - comptes « dépensé ce mois 1 732 € », « Sans budget », « – » — absents
  - `+` Compte courant — clé `budget.account.acc-current.inc` absente
  - `−` jusqu'à 0 — clé `budget.account.acc-joint.dec` absente
  - catégories triées / part / dépensé — « 37 % du total · dépensé 890 € » absent
  - stepper catégories — clés `.inc`/`.dec` absentes
  - dépassement rouge — pastille `#B42318` attendue, couleur actuelle différente
  - carte unique — clé `budget.accounts` absente
  - jauge — clé `budget.category.cat-housing.gauge` (LinearProgressIndicator, valeur 0,989, minHeight 4) absente
  - note de fin — absente
  - E2E account_budget — clé `budget.account.acc-current.inc` absente

## Green

- Fichiers : lib/ui/screens/budget/budget_screen.dart, lib/domain/budget/month_spent.dart, lib/application/month_spent.dart, lib/ui/theme/palettes.dart (jeton `danger` #B42318), lib/l10n/app_{fr,en}.arb (+ générés)
- Changement : écran refait selon la maquette (retour rond 44, titre sur deux lignes, récapitulatif avec pastille/jauge/« Catégories »/« Non réparti », comptes dans une carte avec stepper 50 €, catégories triées avec part/dépensé/stepper 10 €/jauge, note). Dépensé du mois par compte et par catégorie : fonction pure `monthSpent` + provider `monthSpentProvider`. Ligne entière tappable pour la saisie au clavier ; 0 est enregistré comme « sans budget » (null).
- Suite : 1173 réussis / 3 échoués (baseline 1164 réussis, 0 échoué) ; rouge 12/12 et E2E account_budget passent. Échecs : budget_screen_test.dart (résumé « 2 450 € » ; « Courses 650 -> 800 » `findsNWidgets(2)` sur « 2 600 € »), no_dark_cards_test.dart:12 (libellé « Budgets des comptes » devenu « Budget des comptes »).
- Questions ouvertes : `just lint` échoue sur un import dupliqué dans integration_test/account_budget_test.dart:11 (fichier rouge, non modifiable) ; les 3 tests existants obsolètes à adapter.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/domain/budget/month_spent.dart — `monthSpent` n'a pas de test unitaire dédié (filtre du mois, revenus et virements exclus ne sont vus qu'à travers l'écran) — ajouter `test/domain/budget/month_spent_test.dart`.
  - lib/ui/screens/budget/budget_screen.dart:171 — `Colors.white` en dur — l'exposer via la palette (ex. `onDanger`).
  - budget_screen.dart:48-57 — 0 enregistré comme null (« sans budget ») : acceptable, cohérent avec « Sans budget » et le plancher du stepper ; la ligne entière ouvre le clavier : acceptable (G09, montant seul reste tappable).
  - budget_screen.dart — `_categoryRow` reçoit 7 paramètres dont `setCategory`/`money` ; pourrait être un widget.
  - Tests adaptés (« Catégories 2 450 € », « Budget des comptes », import en double) : acceptables, ils suivent les libellés de la maquette ; le « Budgets des catégories » retiré n'existe plus.

## Answer

- Écran Budget mensuel d'après la maquette : retour rond 44, titre « Budget mensuel » sur deux lignes ; récapitulatif « Budget des comptes » avec pastille (non répartis / Réparti / Dépassement en `danger`), jauge, « Catégories … » et « Non réparti … ».
- Comptes dans une carte (`budget.accounts`) : « dépensé ce mois », stepper − / + (50 €, plancher 0 ⇒ « Sans budget », budget enregistré à null).
- Catégories triées par budget décroissant : part du total, dépensé, stepper (10 €), jauge fine ; toute la ligne ouvre la saisie au clavier (G09).
- Note de fin. Dépensé du mois par `monthSpent` (domaine, pur) et `monthSpentProvider`. Jeton de palette `danger`.
- `DemoData` sans budget de compte : reporté (FOLLOWUPS) ; les tests posent Courant 2 000 € et Joint 600 €.
- Tests existants adaptés aux libellés de la maquette (budget_screen_test, no_dark_cards_test) ; import en double retiré de l'E2E.
- Vérifié : suite complète (green) 1173 + 3 échecs de libellés, corrigés ensuite (test/ui/screens/budget + no_dark_cards verts) ; `just lint` propre ; `just e2e-file account_budget` vert.
