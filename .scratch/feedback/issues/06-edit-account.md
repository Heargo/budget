# Modifier un compte depuis sa carte

Status: ready-for-agent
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
