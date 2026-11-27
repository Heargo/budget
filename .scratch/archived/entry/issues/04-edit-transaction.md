# Modifier ou supprimer une opération

Status: resolved
Type: task
Blocked by: D01, S02
UI: oui

Spec: `../spec.md`

## À faire

- Toucher une opération (Accueil, et toute liste d'opérations) ouvre l'écran Ajout prérempli, titre « Modifier l'opération », bouton Supprimer (confirmation).
- Une opération source `bank` ou `matched` : montant et date en lecture seule (c'est la banque qui fait foi) ; catégorie et libellé modifiables.
- Modifier un virement modifie les deux mouvements.

## Critères d'acceptation

- [x] Modifier le montant d'une saisie manuelle met à jour la base et le total de l'accueil.
- [x] Une opération rapprochée n'a pas de pavé actif.
- [x] Supprimer un virement supprime les deux mouvements.
- [x] E2E : modifier « Boulangerie » de 4,20 à 5,00.

## Comments

- Reprise de la review S01 : formater le montant affiché selon la langue (`intl`), désactiver Enregistrer pendant l'écriture, message si un virement n'a qu'un compte.

## Baseline

`just test-summary` (develop, après A03) : 205 passed, 0 failed.

## Seams

- **Cas d'usage `updateTransaction` / `deleteTransaction`** dans un `ProviderContainer` (base démo) : attrape la modification d'une saisie manuelle, le refus de changer montant/date d'une opération `bank`/`matched`, la modification et la suppression d'un virement sur ses deux mouvements ; rate l'UI.
- **Accueil → toucher une opération → écran Ajout en mode modification**, monté par `pumpApp` : attrape le titre « Modifier l'opération », le préremplissage (montant formaté selon la langue, catégorie, compte), le pavé inactif pour une opération rapprochée, Supprimer + confirmation, le total de l'accueil mis à jour, la garde contre le double appui sur Enregistrer ; rate l'app complète.
- **E2E `integration_test/edit_transaction_test.dart`** : modifier « Boulangerie » de 4,20 à 5,00.

## Red

- Fichiers de test : `test/application/edit_transaction_test.dart`, `test/ui/screens/add/edit_transaction_test.dart`, `integration_test/edit_transaction_test.dart`
- Lancer : `flutter test test/application/edit_transaction_test.dart` ; `flutter test test/ui/screens/add/edit_transaction_test.dart --plain-name "<nom>"` (un par un : un échec widget bloque ~100 s) ; `xvfb-run -a flutter test integration_test/edit_transaction_test.dart -d linux` (non exécuté ici : `ninja` absent, le build Linux échoue ; le fichier passe `flutter analyze`)
- API attendue (dans `lib/application/entry.dart`, mêmes conventions que `addTransaction`) :
  - `Future<void> updateTransaction({required TransactionRepository repository, required Transaction transaction})` : remplace l'opération de même `id` par la version modifiée (montant signé). Source `bank`/`matched` : si montant ou date diffèrent de l'existant, lève une `BudgetError` (nouveau sous-type) sans rien écrire ; catégorie et libellé restent modifiables. Si `transferId != null`, met à jour les deux mouvements (l'autre reçoit le montant opposé, même date et libellé).
  - `Future<void> deleteTransaction({required TransactionRepository repository, required String id})` : supprime l'opération ; pour un virement, les deux mouvements.
  - Le dépôt (`TransactionRepository`) gagne les opérations d'écriture nécessaires (update/delete, dont virement).
  - UI : `AddScreen(editing: Transaction)` (paramètre nommé optionnel) ; titre « Modifier l'opération », bouton « Supprimer » → `AlertDialog` « Supprimer cette opération ? » (« Annuler » / « Supprimer »), aide « Montant et date fixés par la banque » et pavé inactif si source `bank`/`matched`. Toucher une ligne d'opération de l'Accueil l'ouvre. Le bouton `Key('add.save')` a `onPressed == null` dès l'appui (écriture en cours).
- En échec : 17 tests
  - `test/application/edit_transaction_test.dart` (8, échec de compilation : `updateTransaction` / `deleteTransaction` absents) : modification manuelle 4,20 → 5,00 — catégorie/libellé d'une saisie manuelle — refus du montant d'une opération rapprochée — refus de la date d'une opération bancaire — catégorie/libellé d'une rapprochée — virement modifié sur les deux mouvements — suppression d'une saisie manuelle — suppression d'un virement (deux mouvements).
  - `test/ui/screens/add/edit_transaction_test.dart` (8) : ouverture préremplie de Boulangerie — montant « −€4.20 » en EN — Boulangerie 4,20 → 5,00 et total 2 043,37 € — rapprochée : pavé inactif + aide + catégorie modifiable — Supprimer/Annuler conserve l'opération — Supprimer/confirmer supprime et met le total à jour — suppression d'un virement depuis l'écran — Enregistrer désactivé dès l'appui. Tous : « Modifier l'opération » absent (toucher une opération ne fait rien).
  - `integration_test/edit_transaction_test.dart` (1) : Boulangerie 4,20 → 5,00, total 2 043,37 € (même raison ; non exécuté).
- Suite existante : 205 passed, 0 failed (hors nouveaux fichiers).

## Review

Verdict : ship. Must fix : aucun. Consider (non traités, pour un ticket ultérieur) :
- Pas de champ libellé dans l'écran de modification : le libellé est conservé (`updateTransaction` sait le changer).
- `updateTransaction` sur `bank`/`matched` ne verrouille que montant et date ; `accountId`, `source`, `transferId`, `bankReference` restent modifiables par un appelant.
- `_delete` : pas de garde double appui ni de gestion d'erreur (contrairement à Enregistrer).
- Virement en édition : tant que l'autre mouvement n'est pas chargé, « Vers » retombe sur le premier autre compte (visuel seulement).
- `_displayAmount` : signe passé en chaîne ; deux classes `CategoryGrid` dans des fichiers différents.

## Answer

- Cas d'usage `updateTransaction` / `deleteTransaction` (`lib/application/entry.dart`), dépôt étendu (update/delete, virement dans `inTransaction`), nouvelle `BudgetError` pour montant/date d'une opération bancaire.
- `AddScreen(editing:)` : titre « Modifier l'opération », préremplissage (montant formaté selon la langue), Supprimer + confirmation, pavé inactif et aide pour `bank`/`matched`, Enregistrer désactivé pendant l'écriture. Toucher une opération de l'Accueil l'ouvre. Pavé et grille de catégories extraits (`amount_keypad.dart`, `category_grid.dart`).
- Test widget EN corrigé par l'orchestrateur : `_openEdit` attendait le titre français en locale `en` (titre désormais paramétrable).
- Vérifié : `just test-summary` 221 passed (baseline 205), `just lint` propre. E2E écrit mais **non exécuté** : `ninja` absent de la machine, le build Linux échoue pour toute la suite `integration_test/` (critère E2E non coché).

- Mise à jour (2026-11-27, après réparation de la suite E2E) : l'E2E passe en headless (`just e2e-summary` : 11/11).
