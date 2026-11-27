# Récurrences et paiements programmés (domaine + base)

Status: ready-for-agent
Type: task
Blocked by: M01
UI: non

Spec: `../spec.md`, `docs/adr/0006-previsions-deterministes.md`

## À faire

- `lib/domain/recurrence/recurrence.dart` : `Recurrence { start, interval: Interval(n ≥ 1, unit: day|week|month), end: RecurrenceEnd.never | until(date) | count(n ≥ 1) }`, `occurrences({from, to})`, `occurrence(k)`, `last` (null si sans fin).
- Mois : on garde le jour d'origine, borné à la fin du mois (31 janv. → 28 févr. → 31 mars).
- Raccourcis `RecurrencePreset` : once, weekly, biweekly, monthly, quarterly, semiannual, yearly, custom(n, unit) → `Recurrence`.
- `ScheduledPayment { id, accountId, amount, categoryId?, label, kind (bill|income|transfer|subscription), recurrence, toAccountId? }` + table + dépôt.
- `lib/domain/recurrence/describe.dart` : description structurée (pour que l'UI construise « Le 27 de chaque mois · 12 fois, dernière le 27 oct. 2027 »).
- Démo : les paiements programmés de la maquette (Assurance auto −54,20 trimestriel le 30, Salaire +2 650 le 1er, Virement → Joint −400 le 1er, Loyer −890 le 2, Virement → Livret A −300 le 3 jusqu'à juin 2027, Électricité −78 tous les 2 mois le 5, Streaming −13,49 le 12, Box −29,99 le 15, Mobile −9,99 le 18 ; Joint : Panier bio −32 chaque jeudi, Assurance habitation −21,50 annuel le 10 déc. ; Livret A : Épargne auto +25 toutes les 2 semaines).

## Critères d'acceptation

- [ ] Mensuel le 31 janv. 2027 : 31 janv., 28 févr., 31 mars, 30 avr.
- [ ] Tous les 10 jours depuis le 27 nov. 2026, `count(3)` : 27 nov., 7 déc., 17 déc. ; `last` = 17 déc. 2026.
- [ ] Mensuel depuis le 27 nov. 2026 `until(27 nov. 2027)` : 13 occurrences.
- [ ] `occurrences(from, to)` ne renvoie que la fenêtre demandée ; `count` est respecté même si la fenêtre commence après le début.
- [ ] Toutes les 2 semaines = tous les 14 jours ; trimestriel = tous les 3 mois.
