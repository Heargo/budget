# Écran Associations : historique de la banque

Status: ready-for-agent
Type: task
Blocked by: N02
UI: oui

Spec : `../spec.md`. Maquette : `?screen=assoc`, et l'entrée depuis `?screen=sync`. **Suivre la maquette au pixel près** : textes, ordre, tailles, couleurs.

## À faire

- Route `AssociationsScreen`. On l'ouvre depuis la carte **Associations** de Synchro, placée sous la carte Open banking :
  - icône chaîne sur fond `a1` ;
  - titre « Associations » ;
  - sous-titre « N transactions bancaires non saisies », ou « Toutes les transactions bancaires sont liées » ;
  - pastille du nombre de non saisies (fond `a3`) et chevron.
- Dans la barre du bas, l'onglet Synchro reste sélectionné sur cet écran.
- En-tête :
  - bouton retour vers Synchro ;
  - pastille « N non saisies » (`a3`), ou « Tout est lié » (`a2`) ;
  - titre « Associations » ;
  - sous-titre « Historique de la banque · dernière synchro <date> ».
- Recherche « Rechercher un libellé bancaire » : cherche dans le libellé bancaire et le libellé de l'opération liée.
- Segment **Toutes / Non saisies / Liées**, puis les pastilles de compte (les mêmes que dans Opérations).
- Ligne de compte : « N transactions · banque » à gauche, « L / N liées » à droite.
- Liste groupée par jour de la banque, le plus récent d'abord. En-tête de jour : la date, et à droite le total des débits. Chaque ligne (même gabarit qu'Opérations) :
  - pastille ronde : icône et couleur de la catégorie de l'opération liée, ou icône banque sur `#EDEDF0` si non saisie ;
  - libellé bancaire brut en police mono ;
  - sous-titre « <compte court> · <libellé de l'opération liée> », ou « <compte court> · non saisie dans l'app » ;
  - montant signé, en vert pour un crédit ;
  - dessous, l'icône chaîne grise, ou l'icône Non saisie orange (`Semantics` « Non saisie dans l'app »).
- État vide : « Toutes les transactions bancaires sont saisies. » (filtre Non saisies), sinon « Aucune transaction ».
- Texte d'aide en bas, celui de la maquette.
- Toucher une ligne ouvre le drawer : coquille vide ici, contenu en N04.
- **Pas de synchro à l'ouverture** ni au changement de filtre.
- FR et EN, montants et dates via `intl`, couleurs par `context.palette`.

## Critères d'acceptation

- [ ] Démo : 14 transactions, « 8 / 14 liées », pastille « 6 non saisies » ; CB SNCF CONNECT PARIS en tête d'« Aujourd'hui » avec l'icône Non saisie.
- [ ] Filtre Non saisies ⇒ 6 lignes ; Liées ⇒ 8 ; pastille Joint ⇒ seulement les transactions du Compte joint.
- [ ] Recherche « carrefour » ⇒ CB CARREFOUR CITY 25/11 (libellé bancaire) ; « salaire » ⇒ VIR SEPA SALAIRE ACME (libellé de l'opération liée).
- [ ] Ouvrir l'écran ne déclenche aucun appel à la source bancaire.
- [ ] Synchro › carte Associations ouvre l'écran ; retour ⇒ Synchro.
- [ ] E2E : Synchro › Associations › filtre Non saisies › la ligne SNCF est là.
