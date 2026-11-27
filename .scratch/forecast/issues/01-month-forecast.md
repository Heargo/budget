# Prévision des dépenses du mois

Status: ready-for-agent
Type: task
Blocked by: M02
UI: non

Spec: `../spec.md`, ADR 0006

## À faire

- `forecastMonth({today, transactions, scheduled, accountFilter, seasonalCoefficient = 1, annualHabits = []})` → `MonthForecast { spent, variableDailyAverage, remainingDays, remainingScheduled, habitsPart, total }`.
- Provider `monthForecastProvider(accountFilter)`.

## Critères d'acceptation

- [ ] Cas construit à la main : 3 mois précédents de 92 jours avec 3 680 € de dépenses variables → moyenne 40 €/j ; au 27 nov. (3 jours restants), 1 000 € dépensés, une échéance de 54,20 € le 30 → total 1 174,20 €.
- [ ] Les virements et les échéances déjà passées ne sont pas comptés en double.
- [ ] Avec un coefficient 1,06 : 1 000 + 40 × 3 × 1,06 + 54,20 = 1 181,40 €.
- [ ] Le filtre de compte restreint transactions et échéances.
