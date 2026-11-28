# Liste des opérations : filtrer, modifier, supprimer

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Liste des opérations)

## À faire

- Nouvel écran `lib/ui/screens/operations/operations_screen.dart`, poussé depuis l'accueil par le lien « Tout voir » (`Key('home.operations.all')`) à côté du titre « Dernières opérations ».
- Provider de la liste filtrée dans `lib/application/` : mois, compte, type (tout, dépenses, revenus, virements), recherche (libellé et nom de catégorie, sans accents ni casse). Un virement donne une seule ligne (« Courant → Joint »). Groupes par jour, total des dépenses par jour et total filtré.
- Ligne : `Key('operations.row.<id>')` (pour un virement, l'id du mouvement débiteur), icône de catégorie, libellé, catégorie · compte, badge de source, montant signé. Toucher → `AddScreen(editing: t)` ; balayage vers la gauche → confirmation → `deleteTransaction`.
- Filtres : sélecteur de mois (celui de U03), pastilles de compte (`Key('operations.account.<id>')`, initialisées sur le filtre de l'accueil), segments de type (`Key('operations.type.<expense|income|transfer|all>')`), champ de recherche (`Key('operations.search')`). Liste vide : message « Aucune opération ».
- Écran Ajout en modification d'une opération `bank` / `matched` : bandeau `Key('edit.bankBanner')` « Validée par la banque », bouton « Modifier quand même » (`Key('edit.unlock')`) qui, après confirmation, déverrouille montant et date. `updateTransaction` accepte alors le changement (paramètre explicite, par exemple `overrideBank: true`) ; sans lui, le refus de S04 reste.
- Confirmation de suppression d'une opération `bank` / `matched` (liste et écran Ajout) : texte d'avertissement propre (relevé bancaire, pas recréée par la synchro, solde décalé).
- Libellés dans `app_fr.arb` et `app_en.arb`. Marge basse de U04.

## Critères d'acceptation

- [ ] « Tout voir » ouvre Opérations sur le mois et le compte de l'accueil ; novembre 2026, tous comptes : 14 opérations groupées par jour, la plus récente en haut (« Boulangerie » sous « Aujourd'hui »).
- [ ] Filtre Joint : 4 opérations ; type Revenus : seulement « Salaire » ; recherche « pharma » : les deux « Pharmacie » ; recherche « courses » trouve aussi les opérations de la catégorie Courses.
- [ ] Un virement saisi de Courant vers Joint apparaît une seule fois, avec le sens « Courant → Joint » ; le supprimer supprime ses deux mouvements.
- [ ] Le total filtré est la somme des dépenses visibles.
- [ ] Toucher « Boulangerie » ouvre la modification ; changer le montant met à jour la liste et le total.
- [ ] Balayer « Boulangerie » puis confirmer la supprime, sans avertissement banque ; balayer « Auchan » (`bank`) montre l'avertissement banque avant de supprimer.
- [ ] Ouvrir « Carrefour City » (`matched`) : bandeau « Validée par la banque », montant verrouillé ; « Modifier quand même » + confirmation le déverrouille, et l'enregistrement change le montant en base, source inchangée.
- [ ] `updateTransaction` refuse toujours un changement de montant sur `bank` / `matched` sans le déverrouillage explicite.
- [ ] E2E : ouvrir Opérations, chercher « boulangerie », la supprimer.
