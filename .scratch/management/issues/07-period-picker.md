# Période affichée : jour, semaine, mois, année

Status: ready-for-agent
Type: task
Blocked by: G01, G09
UI: oui

Spec: `../spec.md` (Période affichée : jour, semaine, mois, année)

## À faire

- Domaine : type `Period` (`day`, `week`, `month`, `year` + date de début), `contains(date)`, `next`/`previous`, libellé ; budget d'une période à partir d'un budget mensuel (`budgetFor(period, monthly)`, semaines à cheval sur deux mois incluses). Fonctions pures, `today` en paramètre.
- `lib/application/dashboard/` : `shownMonthProvider` (U03) devient un provider de période ; défaut = mois en cours. Le résumé (`month_summary`) se calcule sur la période ; prévision seulement pour le mois en cours.
- Accueil : le bouton `Key('home.month')` (renommé ou gardé, documenté) ouvre une feuille avec les segments `Key('period.unit.<day|week|month|year>')` et la liste `Key('period.item.<yyyy-MM-dd>')` (date de début). « Revenir à aujourd'hui » `Key('period.today')`.
- Textes de l'accueil selon la période (titre, « Dépensé … », tuiles reste / par jour, « Moyenne par mois » pour l'année).
- Écran Opérations (G01) : même feuille à la place du sélecteur de mois.
- Libellés fr / en (semaine « 23–29 nov. »).

## Critères d'acceptation

- [ ] Au vendredi 27/11/2026 : « Semaine » propose d'abord 23–29 nov. ; « Jour » d'abord aujourd'hui ; aucune période future.
- [ ] Semaine du 23 au 29 nov. : dépensé = dépenses du 23 au 27 ; budget = 7 × budget mensuel / 30.
- [ ] Semaine du 30 nov. au 6 déc. : budget = 1 × (budget / 30) + 6 × (budget / 31).
- [ ] Jour : budget = budget mensuel / jours du mois ; les dernières opérations sont celles du jour.
- [ ] Année 2026 : dépensé = dépenses de 2026, budget × 12, moyenne par mois = dépensé / 11 (au 27/11, mois en cours compris).
- [ ] La prévision n'apparaît que pour le mois en cours.
- [ ] « Revenir à aujourd'hui » ramène au mois en cours ; un redémarrage aussi.
- [ ] Opérations : choisir la semaine en cours filtre la liste sur cette semaine.
- [ ] E2E : passer l'accueil en vue semaine et lire le dépensé de la semaine.
