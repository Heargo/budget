# Solde prévu sur 30 jours

Status: ready-for-agent
Type: task
Blocked by: P02, A02
UI: oui

Spec: `../spec.md`, ADR 0006

## À faire

- Domaine : `forecastBalance({account, today, days: 30, scheduled, habits, dailyVariable, coefficients, includeVariable})` → 31 points + événements (échéances, habitudes) datés.
- UI (écran Comptes, sous les cartes) : carte « Solde prévu · <compte> », courbe `fl_chart` avec zone pastel et points d'événements, axe 27 nov. → 27 déc., tuiles « Dans 30 jours » et « Point bas · <date> », interrupteur « Inclure les dépenses variables estimées (X €/jour) » ; les habitudes annuelles apparaissent dans la liste des programmés (« Habitude annuelle · vue en 2024 et 2025 »).

## Critères d'acceptation

- [ ] Domaine, cas à la main : solde 1 000 €, échéance +2 000 € à J+4 et −900 € à J+5, variable 10 €/j coefficient 1 → J+30 = 1 800 € ; point bas J+3 = 970 €.
- [ ] Une récurrence hebdomadaire compte chaque semaine de la fenêtre.
- [ ] Interrupteur désactivé : la part variable disparaît.
- [ ] Test widget : sélectionner Livret A change le titre de la carte et la liste.
- [ ] E2E : Comptes → Compte joint → la carte affiche « Solde prévu · Compte joint ».
