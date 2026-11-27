# Statistiques : onglet Tendance

Status: resolved
Type: task
Blocked by: T01
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [x] Domaine : totaux des 6 derniers mois ; le mois courant a une part réelle et une part prévue (prévision − dépensé).
- [x] Les étiquettes de mois sont localisées (Juin … Nov. en FR).
- [x] E2E : onglet Tendance → « Comment est calculée la prévision ? » visible.

## Baseline

`just test-summary` (develop, après T03) : 274 passed, 0 failed. `just e2e-summary` : 13 passed (87 s).

## Seams

- **Fonction pure de `lib/domain/stats/`** (totaux des 6 derniers mois, `today` en paramètre, prévision du mois passée en argument) : attrape les 6 totaux, la part réelle et la part prévue (prévision − dépensé) du mois courant, l'exclusion des revenus et virements ; rate l'UI.
- **Écran Statistiques, onglet Tendance** en test widget (`pumpApp`, base `seedDemoWithHistory`) : attrape les 6 barres, les étiquettes de mois localisées (« Juin » … « Nov. » en FR, et une vérification en EN), la ligne de budget, la carte « Comment est calculée la prévision ? » ; rate le rendu exact des hachures.
- **E2E `integration_test/stats_trend_test.dart`** : onglet Tendance → « Comment est calculée la prévision ? » visible.

Note : `enum StatsTab` (T03) gagne la valeur `trend`.

## Red

- Fichiers de test : `test/domain/stats/trend_test.dart`, `test/ui/screens/stats/trend_test.dart`, `integration_test/stats_trend_test.dart`
- Lancer : `flutter test test/domain/stats/trend_test.dart test/ui/screens/stats/trend_test.dart` ; `just e2e-file stats_trend`
- Contrat : `monthlyTrend(List<Transaction>, DateTime today, {required Money forecast})` dans `lib/domain/stats/monthly_trend.dart` → 6 éléments `{DateTime month, Money actual, Money projected}` ; `StatsTab.trend` ; clés `stats.trend.bar.<yyyy-mm>`, `stats.trend.label.<yyyy-mm>` (contient le Text de l'étiquette), `stats.trend.budgetLine` ; onglet FR « Tendance » ; carte « Comment est calculée la prévision ? ».
- En échec : 8 tests, une ligne chacun :
  - domaine (6 tests : 6 mois juin→nov, mois passés sans part prévue, mois courant réel + prévue, revenus/virements exclus, prévision < dépensé → 0, passage d'année) — `monthly_trend.dart` / `monthlyTrend` manquants (compilation)
  - widget (3 tests : 6 barres + ligne de budget + carte, étiquettes FR « Juin … Nov. », étiquettes EN « Jun … Nov ») — `StatsTab.trend` manquant (compilation)
  - E2E (1 test : onglet Tendance → carte visible) — onglet « Tendance » introuvable

## Green

- Fichiers : `lib/domain/stats/monthly_trend.dart`, `lib/application/stats.dart` (`trendProvider`), `lib/application/navigation.dart`, `lib/ui/screens/stats/trend_tab.dart`, `lib/ui/screens/stats/stats_screen.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `monthlyTrend` (6 mois, part prévue = max(0, prévision − dépensé) pour le mois courant) ; `StatsTab.trend` et onglet « Tendance » (barres réel + prévu, ligne de budget = somme des budgets des catégories de dépense, carte explicative de la prévision, étiquettes de mois localisées). EN : `statsTabEvolution` = « Evolution », nouvel onglet = « Trend ».
- Suite : 283 réussis / 0 échoué (baseline 274) ; lint propre ; `just e2e-file stats_trend` passe
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/screens/stats/stats_screen.dart:13 — le doc comment liste 3 onglets ("Evolution", "Categories" and "Season") — ajouter "Trend".
  - test/ui/screens/stats/trend_test.dart — rien n'attrape la hauteur des barres ni la part prévue (seulement présence des clés) ; une inversion réel/prévu ou un budget mal sommé passerait au vert. Ajouter un test sur la hauteur/présence de la part prévue du mois courant, ou extraire la mise à l'échelle dans une fonction pure.
  - lib/application/stats.dart:~190 — la somme des budgets (catégories de dépense non archivées) est de la règle métier dans la couche application ; envisager `lib/domain/stats/`, avec test unitaire (aujourd'hui seulement couverte via la présence de la ligne).
  - lib/ui/screens/stats/trend_tab.dart — l'écran calcule max et hauteurs (`h`) ; acceptable (présentation), mais la ligne de budget est rendue même si budget = 0 (posée en bas) ; la masquer.
  - Critères d'acceptation du ticket non cochés ; Status encore `claimed`.
  - Renommage EN statsTabEvolution → "Evolution" : cohérent, aucun test ne dépendait de l'ancienne valeur.

## Answer

- Domaine : `monthlyTrend` (`lib/domain/stats/monthly_trend.dart`) : totaux des 6 derniers mois (revenus et virements exclus), part prévue du mois courant = max(0, prévision − dépensé).
- Application : `trendProvider` ; `StatsTab.trend`.
- UI : onglet Tendance (barres réel + part prévue, ligne de budget, carte « Comment est calculée la prévision ? », étiquettes de mois localisées).
- Décision : en anglais, l'onglet Évolution s'appelait « Trend » ; il devient « Evolution », et « Trend » va au nouvel onglet.
- Vérifié : 283 passed (baseline 274), `just lint` propre, `just e2e-summary` 14/14 en 92 s. Consider reportés dans `.scratch/FOLLOWUPS.md`.
