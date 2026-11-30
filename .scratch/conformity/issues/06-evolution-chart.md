# Graphique Évolution lisible : couleurs, légende qui isole, lecture d'un jour

Status: claimed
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

- [ ] Carte blanche ; couleurs et tracés des cinq séries comme ci-dessus (lus sur les widgets de légende et le peintre du graphique).
- [ ] Toucher « Moy. 3 mois » dans la légende : entrée sélectionnée, autres séries estompées ; second appui : retour à l'état normal.
- [ ] Toucher le graphique au 16 nov. (`DemoData`) : bulle « 16 nov. » avec Ce mois et les séries disponibles, valeurs égales aux cumuls de ce jour ; au 29 : « 29 nov. · prévu » et « Projection ».
- [ ] Sans historique (pas de moyenne ni de N−1) : ni légende ni ligne de bulle pour ces séries.
- [ ] Les tests U10 / G05 de l'Évolution passent (adaptés au fond blanc) ; E2E : la suite passe.

## Baseline

`flutter test` : ~1240 tests verts (après C05), plus les instables connus.

## Seams

- **Onglet Évolution en test widget** (`pumpApp`, `DemoData` + historique synthétique des tests U10 / G05 pour la moyenne et N−1) par les clés de légende (`stats.evolution.legend.<serie>`), la clé du graphique (`stats.evolution.chart`), la bulle (`stats.evolution.tip`) et la sémantique : attrape carte blanche, couleurs et tracés des séries (lus sur les entrées de légende et sur les propriétés publiques du peintre / des séries exposées), mise en avant par la légende et retour, lecture d'un jour au toucher (date, lignes, valeurs = cumuls), passage à « Projection » après aujourd'hui, séries absentes sans historique ; rate le rendu pixel.
- **E2E `integration_test/stats_test.dart`** (complété) : toucher le graphique Évolution, la bulle apparaît.

## Red

## Green

## Review

## Answer
