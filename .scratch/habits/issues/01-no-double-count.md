# Habitudes annuelles : détection resserrée, sans double comptage

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md`

## À faire

- Domaine (`lib/domain/forecast/`) : fonction pure `classifySpending(history, scheduled, habitStates, today)` → pour chaque dépense passée `scheduled` | `habit` | `variable` (spec), et `detectAnnualHabits` resserrée : groupes réguliers (≥ 6 des 12 derniers mois) exclus, moyenne ≥ 30 €, dépenses `scheduled` ignorées.
- `lib/application/forecast.dart` et `lib/application/stats.dart` : moyenne journalière et coefficients saisonniers calculés sur les seules dépenses `variable` ; habitudes et échéances inchangées. Une habitude désactivée retombe en `variable`.
- Onglet Saison (`lib/ui/screens/stats/season_tab.dart`) : habitudes triées par montant décroissant, visibles si ≥ 50 €, les autres repliées sous « N autres habitudes » (dépliable, `Key('stats.season.moreHabits')`), interrupteurs conservés. Libellés dans les deux ARB.
- Amender `docs/adr/0006-previsions-deterministes.md`.
- Recalculer les chiffres de démo attendus par les tests existants (prévision du mois, solde prévu, coefficients, Saison) et les justifier dans `## Answer`.

## Critères d'acceptation

- [ ] Une catégorie présente chaque mois (Courses) ne produit aucune habitude, même avec 3 ans d'historique.
- [ ] Cadeaux de Noël (~420 € fin décembre, 2 ans) reste une habitude ; une dépense annuelle de 12 € ne l'est pas.
- [ ] Une dépense d'habitude des 3 derniers mois n'entre pas dans la moyenne journalière ; une habitude désactivée y entre.
- [ ] Le coefficient de décembre n'inclut plus les cadeaux de Noël détectés comme habitude.
- [ ] Une opération importée au même montant qu'un paiement programmé, à ±3 jours d'une de ses occurrences et sur le même compte, n'entre ni dans la moyenne ni dans une habitude (loyer, abonnement annuel).
- [ ] Sur la démo, la prévision du mois = dépensé + variable + échéances + habitudes, sans aucune dépense comptée deux fois (test qui somme les parts et vérifie la classification de chaque opération).
- [ ] Saison : seules les habitudes ≥ 50 € sont visibles, triées par montant ; « N autres habitudes » déplie les autres ; une habitude repliée et activée compte toujours dans la prévision.
- [ ] E2E : l'onglet Saison montre les grosses habitudes de la démo et la ligne repliée.
