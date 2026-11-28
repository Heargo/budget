# Accueil : choisir le mois affiché

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Date de l'accueil — décision à confirmer)

## À faire

- `_MonthButton` de l'accueil devient un bouton (`Semantics` bouton, 48 dp) qui ouvre un sélecteur de mois : les mois qui ont des opérations, jusqu'au mois en cours, le plus récent en haut.
- Un provider de mois affiché (défaut : mois du `Clock`), lu par `monthSummaryProvider` : total, catégories et opérations du mois choisi.
- Mois passé : réel seul, sans prévision ni « reste à dépenser » ; le libellé du bouton affiche ce mois. Mois en cours : affichage actuel inchangé.
- Retour au mois en cours : choisir ce mois dans le sélecteur ; et à chaque relance de l'app.

## Critères d'acceptation

- [ ] Toucher le mois ouvre le sélecteur.
- [ ] Sur la démo, choisir octobre affiche le total d'octobre et ses opérations, sans prévision.
- [ ] Revenir au mois en cours rend la prévision.
- [ ] Le filtre de compte s'applique aussi au mois choisi.
- [ ] E2E : ouvrir le mois précédent depuis l'accueil.
