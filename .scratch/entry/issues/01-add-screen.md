# Écran Ajout : dépense, revenu, virement

Status: ready-for-agent
Type: task
Blocked by: F02, M01
UI: oui

Spec: `../spec.md`

## À faire

- `lib/ui/screens/add/` : écran du spec sans la feuille Répétition (la ligne Répétition affiche « Une seule fois » et est inactive jusqu'à S02).
- Logique du pavé dans `amount_input_logic.dart` (pure).
- Cas d'usage `addTransaction` / `addTransfer` (application).
- Feuille Compte.

## Critères d'acceptation

- [ ] Logique du pavé : `1`,`2`,`,`,`5`,`0`,`7` → « 12,50 » ; effacer ; « , » seul → « 0, ».
- [ ] Test widget : Dépense 23,40 en Courses sur Compte courant → la base contient une transaction −2 340 centimes, source manual, catégorie Courses.
- [ ] Test widget : Virement 300 de Courant vers Livret A → deux transactions ±30 000 liées ; la feuille Vers ne propose pas Compte courant.
- [ ] Test widget : Revenu affiche les catégories de revenu ; montant vide → message « Saisissez un montant », rien n'est écrit.
- [ ] E2E : depuis l'accueil, « + », saisir 12,50 Restaurants, Enregistrer → retour à l'accueil.
