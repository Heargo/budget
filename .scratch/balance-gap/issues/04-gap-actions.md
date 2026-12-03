# Correction d'écart : ajouter, associer, déplacer, supprimer

Status: ready-for-agent
Type: task
Blocked by: Q03
UI: oui

Spec : `../spec.md` (Actions). Maquette : `?screen=gap`, boutons Ajouter, Associer…, Autre compte, Supprimer.

## À faire

- Manquante : **Ajouter · <catégorie>** (catégorie proposée, appui long ou chevron pour la changer dans la feuille de catégories existante), **Associer…**.
- Absente : **Associer…**, **Autre compte** (feuille de cartes de comptes existante), **Supprimer** (dialogue de confirmation, avec le bandeau « validée par la banque » de G01 si besoin).
- En attente : **Associer…**.
- Mode sélection : bandeau collant (`gap.pick.cancel`), ligne choisie en tête, lignes libres de l'autre côté sans limite de décalage, triées par écart de montant puis de date, texte de comparaison et bouton « Associer ici ». Les filtres sont masqués pendant la sélection.
- Toast après chaque action (« Boulangerie Marie ajoutée dans Courses et pointée », « Montant corrigé à −54,00 € »).

## Critères d'acceptation

- [ ] Ajouter Boulangerie ⇒ opération source banque −6,80 € en Courses, Écart −6,80 €, ligne dans Pointées.
- [ ] Associer… sur CB AMAZON (± 3 j) ⇒ Amazon proposée en premier (« Même montant · 4 j de décalage ») ; Associer ici ⇒ paire pointée.
- [ ] Associer une saisie −45,00 à une transaction −54,00 ⇒ texte « Écart de 9,00 € … », après association la saisie vaut −54,00 €.
- [ ] Autre compte sur Kebab › Compte joint ⇒ la ligne disparaît, l'écart baisse de 9,50 €, le solde du Compte joint baisse de 9,50 €.
- [ ] Supprimer demande confirmation ; Annuler ne change rien.
- [ ] Annuler la sélection rend la liste et les filtres.
- [ ] E2E : Correction d'écart › Ajouter sur une manquante › l'écart et la ligne Manquantes baissent.
