# Statistiques : écran et onglet Évolution

Status: ready-for-agent
Type: task
Blocked by: P02, D01
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [ ] Domaine : `cumulativeSeries(transactions, month, today)` donne 27 points dont le dernier = dépensé ; la projection relie (27, dépensé) à (30, prévision).
- [ ] « vs moyenne 3 mois » et « vs novembre 2025 » affichent des pourcentages signés calculés depuis `DemoData`.
- [ ] Les 7 barres des derniers jours correspondent aux dépenses du 21 au 27 nov.
- [ ] Le filtre de compte choisi sur l'accueil est actif en arrivant.
- [ ] E2E : Accueil → Statistiques → l'onglet Évolution montre « Cumul des dépenses ».
