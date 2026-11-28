# Choisir la date d'une saisie

Status: ready-for-agent
Type: task
Blocked by: U01
UI: oui

Spec: `../spec.md` (Date de saisie)

## À faire

- Écran Ajout : la mention « Aujourd'hui » sous le montant devient une pastille date (`Key('add.date')`) : « Aujourd'hui », « Hier », sinon la date courte localisée.
- Appui → `showDatePicker`, bornes 1er janv. 2000 → aujourd'hui (`Clock`), date initiale = date courante de la saisie.
- La date choisie est celle de l'opération créée (dépense, revenu, virement : les deux mouvements) ; avec une répétition, c'est la date de début de la récurrence (la feuille Répétition la reçoit au lieu de `_today`).
- Édition (S04) d'une saisie manuelle : date modifiable, enregistrée par `updateTransaction`. `bank` / `matched` : pastille inerte (mention « fixé par la banque » conservée).
- Cas d'usage `addTransaction` / `addTransfer` : prennent la date en paramètre si ce n'est pas déjà le cas ; testés dans un `ProviderContainer`.

## Critères d'acceptation

- [ ] Choisir « hier » puis enregistrer : l'opération est datée d'hier, et apparaît dans l'accueil du mois.
- [ ] Choisir le dernier jour du mois précédent : l'opération n'est pas dans le total du mois en cours.
- [ ] Un jour futur n'est pas sélectionnable.
- [ ] Répétition mensuelle à partir du 10 du mois : la première échéance est le 10.
- [ ] Modifier la date d'une saisie manuelle la met à jour en base ; impossible sur une opération rapprochée.
- [ ] E2E : saisir une dépense datée d'hier.
