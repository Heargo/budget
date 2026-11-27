# Accueil : dépenses du mois

Status: ready-for-agent
Type: task
Blocked by: F02, M02, P01
UI: oui

Spec: `../spec.md`

## À faire

- `lib/application/dashboard/` : provider `monthSummaryProvider(accountFilter)` (dépensé, budget, prévision via P01, reste, par jour, top catégories, à venir, dernières opérations) ; `accountFilterProvider`.
- `lib/ui/screens/dashboard/` : écran du spec.

## Critères d'acceptation

- [ ] Avec `DemoData` au 27/11/2026 et le filtre Tous : « 2 042,57 € », « sur 2 450 € de budget », anneau 83 %.
- [ ] Filtre Compte courant : dépensé 1 732,27 € ; les dernières opérations ne montrent que ce compte.
- [ ] Top catégories dans l'ordre Logement, Courses, Restaurants, Transport (filtre Tous).
- [ ] « À venir ce mois » montre Assurance auto −54,20 € le 30 nov.
- [ ] Une opération ajoutée (S01) apparaît en tête des dernières opérations et le total change.
- [ ] E2E : filtre Compte joint puis Tous ; le total change puis revient.
