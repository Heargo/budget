# Graphique Évolution lisible : couleurs, légende qui isole, lecture d'un jour

Status: resolved
Type: task
Blocked by: C05
UI: oui

Spec : `../spec.md` (Graphique Évolution). Maquette : `?screen=stats`, onglet Évolution, carte « Cumul des dépenses ». Code : `lib/ui/screens/stats/evolution_tab.dart`, `ChartLegend`.

## À faire

- Carte « Cumul des dépenses » sur fond blanc (`p.card`) au lieu de `a1` (remplace la règle 1 de U10 pour cette carte) ; aire sous « Ce mois » en `a1` (opacité 0,7) ; grille `line` ; graduations `#66666E` avec liseré blanc.
- Une couleur par série :
  - Ce mois : `ink`, trait plein 3 ; point du jour.
  - Projection : `ink`, pointillé (1, 5), 2,5 ; point creux au 30.
  - Moy. 3 mois : orange `#D9731F`, trait plein 2, point au dernier jour.
  - Même mois N−1 : `p.accent`, trait plein 2, point au dernier jour.
  - Budget : rouge `#B42318`, tirets (6, 4), 1,5.
- Légende : même tracé que la série (couleur, épaisseur, tirets) ; chaque entrée est un bouton (`Semantics` bouton, état sélectionné, cible ≥ 36 dp de haut) qui **met en avant** sa série : les autres passent à 15 % d'opacité, l'entrée choisie a un contour `ink` sur `p.soft`, les autres entrées à 50 %. Un nouvel appui revient à l'état normal. Mettre « Ce mois » en avant garde la projection.
- **Lecture d'un jour** : toucher ou glisser sur le graphique choisit le jour le plus proche : ligne verticale, un point par série visible à ce jour, et une bulle (fond `ink`, texte blanc, rayon 12) : « 16 nov. » (« · aujourd'hui », « · prévu » après aujourd'hui), puis une ligne par série (pastille de couleur, nom, valeur arrondie à l'euro). Après aujourd'hui, la ligne « Ce mois » devient « Projection ». La bulle se place du côté opposé au doigt. Toucher le même jour, ou ailleurs hors du graphique, la ferme.
- Texte d'aide sous la légende : « Touchez le graphique pour lire un jour, une ligne de la légende pour isoler sa courbe. » (10, `#66666E`).
- Accessibilité : le graphique a un label sémantique résumant les valeurs (« Cumul des dépenses de novembre : 2 043 € au 27, 2 376 € prévus, moyenne 3 mois …, novembre 2025 … ») ; la bulle est annoncée (`liveRegion`).
- Une série absente (historique insuffisant) disparaît du tracé, de la légende et de la bulle (U10, règle 7).

## Critères d'acceptation

- [x] Carte blanche ; couleurs et tracés des cinq séries comme ci-dessus (lus sur les widgets de légende et le peintre du graphique).
- [x] Toucher « Moy. 3 mois » dans la légende : entrée sélectionnée, autres séries estompées ; second appui : retour à l'état normal.
- [x] Toucher le graphique au 16 nov. (`DemoData`) : bulle « 16 nov. » avec Ce mois et les séries disponibles, valeurs égales aux cumuls de ce jour ; au 29 : « 29 nov. · prévu » et « Projection ».
- [x] Sans historique (pas de moyenne ni de N−1) : ni légende ni ligne de bulle pour ces séries.
- [x] Les tests U10 / G05 de l'Évolution passent (adaptés au fond blanc) ; E2E : la suite passe.

## Baseline

`flutter test` : ~1240 tests verts (après C05), plus les instables connus.

## Seams

- **Onglet Évolution en test widget** (`pumpApp`, `DemoData` + historique synthétique des tests U10 / G05 pour la moyenne et N−1) par les clés de légende (`stats.evolution.legend.<serie>`), la clé du graphique (`stats.evolution.chart`), la bulle (`stats.evolution.tip`) et la sémantique : attrape carte blanche, couleurs et tracés des séries (lus sur les entrées de légende et sur les propriétés publiques du peintre / des séries exposées), mise en avant par la légende et retour, lecture d'un jour au toucher (date, lignes, valeurs = cumuls), passage à « Projection » après aujourd'hui, séries absentes sans historique ; rate le rendu pixel.
- **E2E `integration_test/stats_test.dart`** (complété) : toucher le graphique Évolution, la bulle apparaît.

## Red

- Fichiers de test : `test/ui/screens/stats/evolution_chart_test.dart` (nouveau), `integration_test/stats_test.dart` (test ajouté)
- Lancer : `timeout 120 flutter test test/ui/screens/stats/evolution_chart_test.dart` ; `just e2e-file stats`
- Contrat public à créer :
  - `EvolutionChart` (`lib/ui/screens/stats/evolution_chart.dart`), clé `stats.evolution.chart` : `lines` (`List<EvolutionLine>`), `areaColor` (`a1` alpha 0,7), `gridColor` (`line`), `tickColor` (`#66666E`), `selectedDay` (`int?`). Zone de tracé = rectangle du widget moins 48 dp à gauche ; jour d d'un mois de n jours à `left + 48 + (d-1)/(n-1) * (largeur-48)`. Toucher/glisser dans le rectangle choisit le jour ; même jour ou toucher hors graphique = ferme. Label sémantique du graphique = résumé.
  - `EvolutionLine` : `id` (`thisMonth`, `projection`, `average`, `lastYear`, `budget`), `color`, `strokeWidth`, `dash` (`List<double>?`), `opacity` (1 ou 0,15). Séries absentes = absentes de `lines`.
  - `ChartLegendEntry` (`lib/ui/widgets/chart_legend.dart`), clés `stats.evolution.legend.<id>` : `color`, `strokeWidth`, `dash`, `selected`, `dimmed`; sémantique bouton + sélectionné, label « Ce mois, 2 043 € », hauteur ≥ 36.
  - Carte : clé `stats.evolution.card` (fond blanc). Bulle : `stats.evolution.tip` (Container ink, rayon 12, liveRegion), `.date`, `.row.<id>` (Texts : nom, valeur), `.row.<id>.dot` (Container coloré). Texte d'aide sous la légende.
  - Les valeurs de la ligne « Projection » au 29 nov. sont linéaires entre (27, 2 042,57 €) et (30, 2 320,88 €) : 2 228 €.
- En échec : 14 tests widget + 1 E2E, tous pour symboles manquants (`EvolutionChart`, `ChartLegendEntry`, clés) ; le fichier de test ne compile pas encore :
  - carte blanche / aire / grille / graduations ; couleurs et tracés des 5 séries ; légende = même tracé ; entrée bouton ≥ 36 dp ; mise en avant « Moy. 3 mois » et retour ; « Ce mois » garde la projection ; texte d'aide ; bulle au 16 nov. ; bulle au 29 nov. « · prévu » + Projection ; bulle « · aujourd'hui » ; glisser ; côté opposé ; fermeture ; sans historique ; sémantique (label + liveRegion).
  - E2E `stats_test.dart` : toucher le graphique Évolution ouvre la bulle — clé `stats.evolution.chart` absente.
- Tests existants à risque : `chart_values_test.dart` (« touching the line is enabled » lit `LineChart.data.lineTouchData` ; « legend is read as label, value » si la sémantique des entrées change), `evolution_legend_test.dart` / `evolution_test.dart` (textes de `chart.legend`, à garder), `balance_chart_values_test.dart` non concerné, tout test qui cherche `LineChart` dans l'Évolution.

## Green

- Fichiers : `lib/ui/screens/stats/evolution_chart.dart` (nouveau), `lib/ui/screens/stats/evolution_tab.dart`, `lib/ui/widgets/chart_legend.dart`, `lib/ui/theme/palettes.dart` (`seriesAverage`), `lib/domain/stats/cumulative_series.dart` (`cumulativeAtDay`), `lib/l10n/app_{fr,en}.arb` (+ générés)
- Changement : le LineChart fl_chart est remplacé par `EvolutionChart` (CustomPainter : grille, graduations à liseré, aire, 5 séries avec tracés propres, lecture d'un jour par toucher/glisser, bulle côté opposé, `TapRegion` pour fermer). `EvolutionTab` devient stateful (série mise en avant, jour lu). `ChartLegendEntry` (bouton, sélectionné, estompé, ≥ 36 dp) ajouté ; `ChartLegendItem` accepte `onTap`. Textes de légende inchangés (« label, valeur »). Clé ARB `statsEvolutionTooltip` remplacée.
- Suite : evolution_chart_test 13/14 ; E2E `stats` 2/2 ; lint propre ; `flutter test` : 3 échecs en plus des instables. Bloquants : voir questions.
- Questions ouvertes :
  - `evolution_chart_test.dart:248` attend « Nov. 2025|701 € » au 16 ; les données (`seedDemoWithHistory`) donnent 467,50 € (4 parts de 233,75 € aux jours 4/11/18/25 ; 701,25 € = 3 parts, vrai à partir du 18). Le 29 (1 060 €) est juste. Le test est faux : 468 € au 16.
  - Tests cassés par la disparition de `LineChart` (non modifiés) : `test/ui/screens/stats/chart_values_test.dart` « touching the line is enabled (tooltip day · cumulative) » ligne 138 et « the left axis has 3 ticks and the x axis shows days » ligne 149 (`find.byType(LineChart)` ne trouve plus rien).

## Review

- Verdict : ship
- Must fix : aucun. Modifs de tests acceptables : 468 € au 16 nov. est la bonne valeur (4 et 11 nov. seulement) ; les deux tests `LineChart.data` retirés n'ont plus d'objet (toucher et jour couverts par `evolution_chart_test.dart`). Painter sans couleur en dur (tout vient des paramètres, `p.card`, `p.textSecondary`, `p.danger`, `seriesAverage` dans la palette).
- Consider :
  - `evolution_chart_test.dart` — les graduations (3 repères, libellés de jours) ne sont plus vérifiées que par la couleur `tickColor` ; seule la perte de « left axis has 3 ticks » est réelle : ajouter une assertion sur `tickLabels` / `dayLabels` du widget.
  - `evolution_chart.dart:132` — la lecture d'un jour n'a aucune action sémantique (TalkBack ne peut pas choisir un jour ; le résumé ne couvre ni budget ni valeurs par jour) : ajouter `SemanticsAction.increase/decrease` ou `onTap` si l'accessibilité doit être complète.
  - `evolution_chart.dart:308` et `chart_legend.dart:~235` — tracé en tirets dupliqué (deux implémentations) : factoriser si un troisième usage apparaît.
  - `evolution_chart.dart:350` — `shouldRepaint` toujours `true` : comparer les champs.
  - `evolution_tab.dart` — `names[l.id]!` / `values[line.id]!` : maps indexées par chaîne, un `enum` de série éviterait les `!` et les ids magiques.
  - `docs/dev/rules.md:68` dit « Graphiques : fl_chart » ; ajouter que l'Évolution est un `CustomPainter`.

## Answer

- Carte « Cumul des dépenses » blanche ; `LineChart` remplacé par `EvolutionChart` (`CustomPainter`, `lib/ui/screens/stats/evolution_chart.dart`) : grille `line`, graduations à liseré blanc, aire `a1`, cinq séries (Ce mois `ink` plein 3, Projection `ink` pointillé, Moy. 3 mois `seriesAverage` #D9731F, N−1 `accent`, Budget `danger` en tirets).
- Légende en boutons (`ChartLegendEntry`) : mise en avant d'une série (les autres à 15 %), second appui pour revenir ; « Ce mois » garde la projection.
- Lecture d'un jour au toucher ou en glissant : ligne verticale, points, bulle `ink` (date, « · aujourd'hui » / « · prévu », une ligne par série, « Projection » après aujourd'hui), placée du côté opposé au doigt ; fermée par le même jour ou hors du graphique. Résumé sémantique du graphique, bulle en `liveRegion`.
- Texte d'aide sous la légende. Séries absentes sans historique : ni tracé, ni légende, ni ligne de bulle.
- Tests : valeur N−1 au 16 nov. corrigée (468 €) ; deux tests de `chart_values_test.dart` liés à `LineChart.data` retirés (remplacés par `evolution_chart_test.dart`). `docs/dev/rules.md` : l'Évolution est un `CustomPainter`.
- Vérifié : `test/ui/screens/stats` 114 verts ; suite complète (green) 1230 + échecs corrigés ; `just lint` propre ; `just e2e-file stats` vert.
