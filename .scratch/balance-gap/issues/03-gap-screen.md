# Écran Correction d'écart : lecture et pointage

Status: ready-for-agent
Type: task
Blocked by: Q02
UI: oui

Spec : `../spec.md` (Écran). Maquette : `?screen=gap`.

## À faire

- `lib/ui/screens/gap/gap_screen.dart` (route depuis Régularisation et depuis la feuille de compte), qui lit `gapReviewProvider(accountId)`.
- Carte de synthèse (soldes, écart, décomposition, progression), segments Période (avec « Remonter d'un mois ») et Décalage toléré, filtres À traiter / En attente / Pointées avec compteurs, liste groupée par jour avec cartes BANQUE / SAISIE et pastille de décalage. Texte « Une saisie de même montant existe à N j » sur une manquante.
- Actions de cette étape : C'est la même, Pas la même, Tout confirmer, Délier.
- Carte Régularisation « Écart de solde » : bouton « Corriger l'écart » (`Key('sync.gap.<accountId>.open')`) qui ouvre l'écran ; feuille de compte : « Pointer avec la banque » pour un compte lié.
- Chargement (indicateur), erreur d'accès bancaire (message + lien Renouveler l'accès), état vide par filtre.
- Toutes les chaînes en FR et EN ; montants et dates via `intl` ; couleurs par `context.palette`.

## Critères d'acceptation

- [ ] Données de démo (historique de la maquette dans la source simulée) : l'écran affiche Solde app 2 148,62 €, Solde banque 2 064,02 €, Écart +84,60 €, et les quatre parts de la maquette.
- [ ] À traiter liste Resto midi / CB SUMUP (à confirmer, « banque +1 j »), Boulangerie, Total, Picard (« ignorée à la synchro »), Kebab ; En attente : Courses Lidl, Cinéma.
- [ ] Décalage ± 3 j : Amazon apparaît en manquante et en absente, avec le texte « … même montant existe à 4 j » ; ± 7 j : pointée.
- [ ] « C'est la même » sur Resto midi ⇒ la ligne passe dans Pointées, le compteur À traiter baisse de 1.
- [ ] « Délier » d'une paire pointée ⇒ les deux lignes reviennent dans À traiter.
- [ ] Régularisation › Écart de solde › Corriger l'écart ouvre l'écran sur le bon compte.
- [ ] E2E : Synchro › Corriger l'écart › C'est la même › la ligne est dans Pointées.
