# Graphiques lisibles : légende partagée, cartes claires, onglet Évolution

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Lisibilité des graphiques, règles 1 à 4 et 7)

## À faire

- `lib/ui/widgets/chart_legend.dart` : `ChartLegend(items: [ChartLegendItem(marker:, label:, value:)])`, marqueurs trait plein, pointillé, tirets, carré, carré hachuré, rond ; grille 2 colonnes (ou ligne qui passe à la ligne), filet au-dessus, libellé 11 et valeur 11 / w600 tabulaire à droite. `Semantics` liste, chaque item « <libellé>, <valeur> ». Racine `Key('chart.legend')`.
- `lib/ui/widgets/chart_card.dart` (ou extension de `PastelCard`) : carte claire de graphique (couleur de palette ou blanc, rayon 26, padding 18, titre 12 w500, sous-titre à droite).
- Onglet Évolution (`evolution_tab.dart`), conforme à la maquette :
  - carte `a1`, titre « Cumul des dépenses », date du jour à droite, montant puis « → <prévu> prévu » ;
  - tracé : cumul du mois (trait `ink` + aire claire), projection (pointillé), moyenne 3 mois (tirets gris), même mois N−1 (tirets `accent`), budget (tirets fins) ; point du jour ; plus aucune étiquette de valeur sur le tracé ; graduations ≥ 10 avec liseré ;
  - axe x « 1 nov. · 8 · 15 · 22 · 30 nov. » ;
  - `ChartLegend` : Ce mois, Projection, Moy. 3 mois, <mois N−1>, Budget, avec valeurs ; une série sans donnée (pas d'historique) disparaît du tracé et de la légende ;
  - « Dépenses par jour » : carte `a2`, valeurs ≥ 10 au-dessus des barres, rien pour un jour à 0 €, aujourd'hui en `accent`.
- Si le domaine ne fournit pas les cumuls journaliers de la moyenne 3 mois et du mois N−1, les ajouter dans `lib/application/stats/` (fonction pure, testée).
- Vérifier visuellement contre la maquette (`?screen=stats`, onglet Évolution), palettes Pastel et Océan.

## Critères d'acceptation

- [x] L'onglet Évolution n'a plus de carte noire ; la carte suit `a1` de la palette.
- [x] Une légende liste Ce mois (2 043 € avec DemoData), Projection, Moy. 3 mois, le mois N−1 et Budget, chacun avec sa valeur.
- [x] Aucun montant n'est dessiné sur les courbes ; les graduations sont lisibles (≥ 10).
- [x] Sans historique (base vide hors mois courant), Moy. 3 mois et N−1 n'apparaissent ni sur le tracé ni dans la légende.
- [x] La légende est lue par TalkBack comme une liste « libellé, valeur ».
- [x] E2E : ouvrir Statistiques, voir la légende d'Évolution.

## Baseline

`just test-summary` : 840 tests, All tests passed!

## Seams

- **Provider ou fonction publique de `lib/application/stats.dart`** dans un `ProviderContainer` (Drift en mémoire, `Clock` fixe) : cumuls journaliers du mois en cours, de la moyenne 3 mois et du même mois N−1 ; série absente (null / vide) quand l'historique manque. Attrape les données des deux nouvelles courbes ; rate le tracé.
- **Écran Statistiques › Évolution et widget `ChartLegend` en test widget** (`pumpApp`, `DemoData`) par `Key('chart.legend')`, textes et `Semantics` : carte claire (plus de `DarkCard` dans l'onglet), légende Ce mois / Projection / Moy. 3 mois / <mois N−1> / Budget avec valeurs, lue comme une liste « libellé, valeur » ; avec une base sans historique, Moy. 3 mois et N−1 absents ; Dépenses par jour sans « 0 € ». Rate le rendu peint (absence d'étiquettes sur les courbes, tailles ≥ 10, couleurs) : vérifié par capture contre la maquette.
- **E2E `integration_test/`** : ouvrir Statistiques, voir la légende d'Évolution.

## Red

- Fichiers de test : `test/application/evolution_series_test.dart`, `test/ui/widgets/chart_legend_test.dart`, `test/ui/screens/stats/evolution_legend_test.dart`, `test/ui/screens/stats/evolution_test.dart` (mis à jour), `test/ui/screens/stats/chart_values_test.dart` (mis à jour), `integration_test/stats_chart_values_test.dart` (mis à jour)
- Contrats choisis : `Evolution.series.average` et `Evolution.series.lastYear` (`List<CumulativePoint>?`, un point par jour du mois 1..30, null sans historique) ; `ChartLegend(items:)`, `ChartLegendItem(marker:, label:, value:)` (`value` optionnelle), `ChartLegendMarker.{solid,dotted,dashed,square,hatchedSquare,circle}` dans `lib/ui/widgets/chart_legend.dart` ; libellés FR « Ce mois », « Projection », « Moy. 3 mois », « Nov. 2025 », « Budget » ; valeurs de la moyenne et de N−1 = total du mois entier, jour 30 (1 107 €, 1 060 €) ; « Dépenses par jour » : pas de seuil, rien pour un jour à 0 €, 4 € du 27 nov. reste affiché. Les clés `stats.evolution.{today,forecast,budget}Label` disparaissent.
- Lancer : `timeout 120 flutter test test/application/evolution_series_test.dart test/ui/widgets/chart_legend_test.dart test/ui/screens/stats/evolution_legend_test.dart test/ui/screens/stats/evolution_test.dart test/ui/screens/stats/chart_values_test.dart` ; `just e2e-file stats_chart_values`
- En échec :
  - evolution_series_test (4 tests) — `series.average` / `series.lastYear` inexistants (compilation)
  - chart_legend_test (3 tests) — `chart_legend.dart` inexistant (compilation)
  - evolution_legend_test : « no black card » — `DarkCard` encore présent ; « legend without history » — pas de `chart.legend` ; (« Dépenses par jour » : garde de non-régression, passe déjà)
  - evolution_test : « shows Cumul… » et « account chosen… » — pas de légende `chart.legend`
  - chart_values_test : légende FR (valeurs), légende EN, sémantique « libellé, valeur », absence des étiquettes `stats.evolution.*Label`, légende EN absente
  - E2E stats_chart_values « shows the chart legend » — pas de `chart.legend`

## Green

- Fichiers : `lib/domain/stats/cumulative_series.dart`, `lib/ui/widgets/chart_legend.dart`, `lib/ui/widgets/chart_card.dart`, `lib/ui/screens/stats/evolution_tab.dart`, `lib/l10n/app_{fr,en}.arb` (+ fichiers générés)
- Changement : `cumulativeSeries` fournit `average` et `lastYear` (cumuls journaliers, null sans dépense dans l'historique). Nouveaux `ChartLegend` et `ChartCard` ; onglet Évolution en cartes `a1`/`a2`, sans étiquette sur les courbes, graduations 10 avec liseré `a1`, légende avec valeurs, axe x « 1 nov. … 30 nov. », point du jour. Clés `stats.evolution.*Label` et `statsForecastLegend` remplacées par `statsLegend*` et `statsForecastPlanned`.
- Suite : 851 tests, tous réussis (baseline 840) ; `just lint` propre. Ligne montant + « → prévu » en `Wrap` (plus de débordement sur écran étroit).
- Questions ouvertes : E2E `stats_chart_values` et capture contre la maquette (Pastel/Océan) non faits.

## Review

- Verdict : fix first, puis corrigé par l'orchestrateur : écart de 14 entre les tuiles et la carte « Dépenses par jour » (le `SizedBox` avait disparu).
- Consider laissés (`.scratch/FOLLOWUPS.md`) : boucle « 3 mois précédents » dupliquée entre `cumulative_series.dart` et `spending_comparison.dart` ; `build` de l'onglet Évolution > 200 lignes (extraire `_DailyBars`, clé `stats.dayBar.<date>` calculée 3 fois) ; `ChartLegend` à grand facteur de police non testé.

## Answer

- `ChartLegend` (`lib/ui/widgets/chart_legend.dart`) : marqueurs plein, pointillé, tirets, carré, carré hachuré, rond ; grille 2 colonnes, filet au-dessus, libellé 11, valeur 11 w600 tabulaire ; `Key('chart.legend')`, `Semantics` « libellé, valeur ». `ChartCard` (`lib/ui/widgets/chart_card.dart`) : carte claire de graphique.
- `cumulativeSeries` fournit `average` (moyenne des 3 mois précédents) et `lastYear` (même mois N−1), cumuls journaliers, null sans historique.
- Onglet Évolution : cartes `a1` (cumul) et `a2` (jours) ; plus aucun montant sur les courbes ; graduations à 10 avec liseré ; axe « 1 nov. … 30 nov. » ; montant et « → prévu » en `Wrap` ; légende Ce mois, Projection, Moy. 3 mois, <mois N−1>, Budget avec la valeur de fin de mois ; séries absentes retirées du tracé et de la légende ; Dépenses par jour : rien pour un jour à 0 €.
- Décisions : la légende donne la moyenne 3 mois et N−1 sur le mois entier, comme la projection (maquette) ; pas de seuil pour les valeurs des barres, seuls les jours à 0 € n'en ont pas.
- Vérifié : `just test-summary` 851 réussis (baseline 840) ; `just e2e-summary` 38 réussis ; lint propre ; capture de l'onglet (Pastel, DemoData sans historique) comparée à la maquette. Palette Océan non capturée.
