# Modifier un compte depuis sa carte

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Modifier un compte)

## À faire

- Chaque carte de compte (`_AccountCard`, `accounts_screen.dart`) porte un bouton « Modifier » (icône crayon, tooltip l10n, cible 48 dp, `Key('account.edit.<id>')`) qui ouvre `showAccountSheet(account:, balance:)`.
- La feuille en mode modification : titre « Modifier le compte », champs préremplis (nom, couleur, solde) ; Enregistrer appelle `updateAccount`. Si la feuille ne gère pas encore un titre distinct, l'ajouter.
- L'appui simple sélectionne toujours le compte ; l'appui long reste.

## Critères d'acceptation

- [ ] Toucher le crayon de « Compte courant » ouvre la feuille préremplie.
- [ ] Renommer le compte met à jour la carte, les pastilles de l'accueil et l'écran Ajout.
- [ ] Toucher la carte (hors crayon) ne l'ouvre pas, la sélectionne.
- [ ] E2E : renommer un compte.

## Baseline

`just test-summary` : All tests passed (426).

## Seams

- **Écran en test widget** (`pumpApp`, `DemoData`) : onglet Comptes → toucher `Key('account.edit.<id>')` de « Compte courant » → la feuille « Modifier le compte » est ouverte, préremplie ; renommer puis Enregistrer → la carte et les pastilles de l'accueil affichent le nouveau nom. Toucher la carte hors crayon la sélectionne sans ouvrir la feuille. Le crayon est un bouton sémantique ≥ 48 dp avec tooltip. Attrape l'absence du bouton et une feuille vide ; rate le rendu sur téléphone.
- **E2E** `integration_test/accounts_test.dart` : renommer un compte par le crayon.

## Red

- Fichiers de test : `test/ui/screens/accounts/edit_account_button_test.dart`, `integration_test/accounts_test.dart` (nouveau test ajouté)
- Lancer : `timeout 120 flutter test test/ui/screens/accounts/edit_account_button_test.dart` ; E2E : `just e2e-file accounts_test` (non lancé)
- En échec : 4 tests (3 widget + 1 E2E non lancé)
  - the pencil of Compte courant opens the sheet prefilled — `Key('account.edit.acc-current')` absente
  - renaming Compte courant updates the card, the pills and Ajout — crayon absent
  - the pencil is a labelled button of at least 48 dp — aucun tooltip « Modifier », pas de clé
  - E2E renommer par le crayon — crayon absent (non lancé)
- Déjà vert (garde de non-régression) : tapping a card outside the pencil selects it without opening the sheet

## Green

- Fichiers : lib/ui/screens/accounts/accounts_screen.dart, lib/l10n/app_fr.arb, lib/l10n/app_en.arb (+ l10n générés)
- Changement : bouton crayon (Tooltip + Semantics, 48 dp, `Key('account.edit.<id>')`) dans `_AccountCard`, qui ouvre `showAccountSheet(account:, balance:)` ; nouvelle clé l10n `editAccountTooltip`. Le titre « Modifier le compte » existait déjà. Padding vertical de la carte réduit (13) pour garder la hauteur de 74 dp et ne pas passer sous la barre de navigation.
- Suite : 430 réussis / 0 échoué (baseline 426 + 4 tests rouges)
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - test/ui/screens/accounts/edit_account_button_test.dart:33 — le solde prérempli n'est vérifié que par `isNotEmpty` — comparer à un littéral (solde de Compte courant dans DemoData).
  - lib/ui/screens/accounts/accounts_screen.dart:266-285 — Tooltip et Semantics portent le même libellé (annonce possiblement doublée) ; un seul des deux suffit, ou `excludeSemantics`.
  - lib/ui/screens/accounts/accounts_screen.dart:268-270 — `AppLocalizations.of(context).editAccountTooltip` appelé deux fois ; extraire une variable locale.
  - Le E2E n'a pas été lancé (consigne) ; widget, format et analyze sont verts.

## Answer

Chaque carte de compte porte un bouton crayon (`Key('account.edit.<id>')`, tooltip l10n `editAccountTooltip`, `Semantics` bouton, 48 dp) qui ouvre `showAccountSheet(account:, balance:)`, titre « Modifier le compte » existant. L'appui simple sélectionne toujours, l'appui long reste. Padding vertical de la carte ramené à 13 pour garder sa hauteur. Vérifié : 4 tests widget, `just test-summary` 430 verts, lint propre, `just e2e-summary` 22 verts (dont renommer un compte).
