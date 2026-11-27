# Modifier ou supprimer une opération

Status: ready-for-agent
Type: task
Blocked by: D01, S02
UI: oui

Spec: `../spec.md`

## À faire

- Toucher une opération (Accueil, et toute liste d'opérations) ouvre l'écran Ajout prérempli, titre « Modifier l'opération », bouton Supprimer (confirmation).
- Une opération source `bank` ou `matched` : montant et date en lecture seule (c'est la banque qui fait foi) ; catégorie et libellé modifiables.
- Modifier un virement modifie les deux mouvements.

## Critères d'acceptation

- [ ] Modifier le montant d'une saisie manuelle met à jour la base et le total de l'accueil.
- [ ] Une opération rapprochée n'a pas de pavé actif.
- [ ] Supprimer un virement supprime les deux mouvements.
- [ ] E2E : modifier « Boulangerie » de 4,20 à 5,00.
