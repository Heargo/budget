# Saisonnalité et habitudes annuelles

Status: ready-for-agent
Type: task
Blocked by: P01
UI: non

Spec: `../spec.md`, ADR 0006

## À faire

- `seasonalCoefficients(history)` → 12 coefficients ; 1 pour un mois sans historique.
- `detectAnnualHabits(history, today)` → `AnnualHabit { key, label, categoryId, window (mois, jour début, jour fin), estimate, occurrences par année }` : même catégorie (ou libellé normalisé proche) dans une fenêtre de ±15 jours, au moins 2 années, hors paiements programmés.
- Historique de démo (spec) ; table `annual_habits`.
- `monthForecastProvider` utilise le coefficient du mois et les habitudes activées du reste du mois.

## Critères d'acceptation

- [ ] Historique synthétique : novembre à 1 060 € et mois moyen 1 000 € deux années de suite → coefficient de novembre 1,06.
- [ ] Une dépense « Cadeaux » de 380 € le 15/12/2024 et 455 € le 18/12/2025 → une habitude, estimation 417,50 €, fenêtre en décembre.
- [ ] Une seule année → pas d'habitude.
- [ ] Avec `DemoData` : les 5 habitudes du spec sont détectées ; la prévision de novembre (Tous) inclut Black Friday ; la désactiver retire ~120 € de la prévision.
