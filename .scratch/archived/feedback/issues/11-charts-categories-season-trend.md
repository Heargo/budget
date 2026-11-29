# Graphiques lisibles : onglets Catégories, Saison, Tendance

Status: resolved
Type: task
Blocked by: U10
UI: oui

Spec: `../spec.md` (Lisibilité des graphiques, règles 1 à 7)

## À faire

Avec `ChartLegend` et la carte claire de U10, conforme à la maquette (`?screen=stats`) :

- **Catégories** (`categories_tab.dart`) : carte blanche « Répartition des dépenses » ; donut 150 centré (total au centre) ; légende en lignes sous le donut : pastille 12, nom (ellipse si trop long), % (gris, aligné à droite), montant (w600, aligné à droite), filet entre lignes. `Key('stats.categories.legend')` conservée. Couleurs du donut distinctes entre catégories voisines.
- **Saison** (`season_tab.dart`) : carte `a2` « Saisonnalité · <années> » ; coefficients affichés (≥ 10) seulement pour les mois prévus (mois en cours et suivant) et les écarts marqués (≥ 1,15 ou ≤ 0,95) ; ligne pointillée du mois moyen visible ; `ChartLegend` : Mois prévus, Autres mois, Mois moyen (×1,00) ; texte d'explication de la maquette. Sans historique suffisant (coefficients tous à 1,00 faute de données) : message « Pas encore assez d'historique » à la place des barres.
- **Tendance** (`trend_tab.dart`) : carte `a3` « 6 derniers mois », sous-titre « <mois début> → <mois fin> » ; barres réelles, part prévue du mois en cours hachurée ; valeur de chaque mois **sous** son libellé (≥ 11, w600), plus rien au-dessus des barres ni sur la ligne budget ; `ChartLegend` : Réel, Prévu d'ici fin <mois> (+<montant>), Budget <montant>. Un mois sans donnée affiche « — », pas « 0 € » ; si aucun mois passé n'a de données, message d'historique insuffisant.
- Vérifier visuellement contre la maquette, palettes Pastel et Océan.

## Critères d'acceptation

- [x] Aucun des trois onglets n'a de carte noire.
- [x] Catégories : chaque ligne de légende tient sur une ligne (nom, %, montant) à 360 dp de large.
- [x] Saison : seuls les mois prévus et les écarts marqués portent un chiffre ; la légende nomme les 3 repères ; historique vide → message.
- [x] Tendance : la valeur de chaque mois est sous son libellé ; la légende donne la part prévue et le budget ; aucun texte ne chevauche la ligne budget.
- [x] Tous les chiffres de ces graphiques font au moins 10.
- [x] E2E : parcourir Catégories, Saison, Tendance et voir chaque légende.

## Baseline

`just test-summary` : 851 tests, All tests passed! (après U10)

## Seams

- **Écrans Statistiques › Catégories, Saison, Tendance en test widget** (`pumpApp`, `DemoData` ; base sans historique pour les cas vides) par textes, `Key('chart.legend')`, `Key('stats.categories.legend')` et `Semantics` : plus de `DarkCard` dans ces onglets ; Catégories : une ligne de légende par catégorie (nom, %, montant) sur une ligne à 360 dp ; Saison : chiffres seulement pour les mois prévus et les écarts marqués, légende à 3 repères, message d'historique insuffisant ; Tendance : valeur de chaque mois sous son libellé, « — » pour un mois sans donnée, légende Réel / Prévu / Budget, message si aucun mois passé n'a de données. Rate le rendu peint (tailles, chevauchements, couleurs) : vérifié par capture contre la maquette.
- **E2E `integration_test/`** : parcourir Catégories, Saison, Tendance et voir chaque légende.

## Red

- Fichiers de test : `test/ui/screens/stats/categories_legend_test.dart`, `test/ui/screens/stats/season_legend_test.dart`, `test/ui/screens/stats/trend_legend_test.dart`, `test/ui/screens/stats/chart_values_test.dart` (groupes Season et Trend mis à jour), `integration_test/stats_chart_legends_test.dart`
- Lancer : `timeout 120 flutter test test/ui/screens/stats/categories_legend_test.dart test/ui/screens/stats/season_legend_test.dart test/ui/screens/stats/trend_legend_test.dart test/ui/screens/stats/chart_values_test.dart` ; `just e2e-file stats_chart_legends`
- En échec : 22 tests
  - categories_legend : carte blanche « Répartition des dépenses » — titre absent, `DarkCard` présent
  - categories_legend : donut 150 et légende dessous — donut à 180
  - categories_legend : une ligne par catégorie à 360 dp — débordement de 31 px, légende en `Wrap` sans colonnes
  - categories_legend : % et montants alignés à droite — idem, pas de colonnes
  - categories_legend : montants w600, % non — idem
  - season_legend : carte claire titrée « Saisonnalité · <années> » — `DarkCard` présent
  - season_legend : chiffres seulement pour mois prévus et écarts marqués — `bar.1.value` existe encore
  - season_legend : chiffres ≥ 10 — taille 9
  - season_legend : légende à 3 repères — `chart.legend` absent
  - season_legend : texte d'explication de la maquette — absent
  - season_legend : sans historique, message — absent, barres affichées
  - trend_legend : carte claire, sous-titre « juin → nov. 2026 » — `DarkCard` présent
  - trend_legend : valeur sous le libellé, w600, 11 — valeur au-dessus
  - trend_legend : novembre = réel seul, prévu dans la légende — texte « 2 043 €\n+278 € prévu » dans la barre
  - trend_legend : budget pas écrit sur la ligne — « Budget » absent (texte « Budget 2 450 € » sur la ligne)
  - trend_legend : légende Réel / Prévu d'ici fin nov. / Budget — `chart.legend` absent
  - trend_legend : mois sans donnée « — » — affiche « 0 € »
  - trend_legend : aucun mois passé → message — absent
  - chart_values Season : légende « Mois moyen (×1,00) » — `chart.legend` absent
  - chart_values Trend : novembre réel + « +278 € » dans la légende — pas de légende, valeur avec « +278 € prévu »
  - chart_values Trend (en) : « €2,043 » seul, « +€278 » en légende — idem
  - E2E stats_chart_legends : parcours Catégories, Saison, Tendance — « Répartition des dépenses » absent

## Green

- Fichiers : `lib/ui/screens/stats/{categories,season,trend}_tab.dart`, `lib/application/{stats,forecast}.dart`, `lib/ui/widgets/period_sheet.dart`, `lib/ui/screens/dashboard/home_screen.dart`, `lib/l10n/app_{fr,en}.arb` (+ fichiers générés)
- Changement : les trois onglets passent sur `ChartCard` (a2 / a3) et `ChartLegend` : légende Catégories en lignes à colonnes fixes (nom, % gris, montant w600), donut 150 ; Saison avec chiffres limités aux mois prévus et écarts marqués (`Season.showsValue`, `hasHistory`, années), ligne du mois moyen en ink, texte d'explication, message sans historique ; Tendance avec valeur sous le libellé (« — » sans donnée), part prévue hachurée, légende Réel / Prévu / Budget (`Trend.hasHistory`), plus de texte sur la ligne budget. Clés ARB ajoutées, `statsSeasonLegend` et `statsTrendProjected` supprimées. Les 5 tests de categories_legend échouaient aussi à cause d'un débordement de 31 px de l'en-tête de l'accueil à 360 dp (`PeriodButton`) : corrigé par `Flexible` + ellipse.
- Suite : 869 réussis, 0 échoué (baseline 851 + les tests rouges) ; les 4 fichiers rouges passent (37) ; E2E `stats_chart_legends` passe ; `just lint` propre ; aucun fichier de test non indexé modifié. Vérification visuelle contre la maquette (Pastel, Océan) non faite.
- Questions ouvertes : couleurs du donut « distinctes entre voisines » non traitées (aucun test, `ColorRef.palette(9)` de la catégorie Cadeaux à vérifier visuellement) ; la capture contre la maquette reste à faire.

### Corrections de review

- Donut Catégories : couleurs de série par rang (`chartSeriesColors(Palette)` dans `lib/ui/theme/palettes.dart`, 7 couleurs de la maquette), pastilles de la légende du donut idem ; lignes de catégories inchangées.
- Tendance : barres passées `ink` 35 %, mois en cours `ink` plein ; part prévue hachurée à 45 degrés (ink 2 px / blanc 70 % 4 px) ; ligne budget en tirets `ink` (absente si budget 0), échelle max x 1,1 ; marqueur Budget en tirets `ink`.
- `ChartLegend` : un item dont libellé + valeur ne tient pas dans une colonne prend toute la largeur (aucune troncature).
- Catégories : colonne montant de largeur minimale 76 qui s'étend à son contenu, nom en ellipse.
- Suite : 869 réussis, 0 échoué ; lint propre ; aucun test modifié. Captures Pastel/Océan non refaites.

## Review

- Verdict : fix first.
- Must fix traités :
  - le fichier `integration_test/zz_tmp_shot_test.dart` était un script de capture de l'orchestrateur, supprimé ;
  - la vérification visuelle a été faite (Pastel, Océan, avec et sans historique de démo) ;
  - couleurs du donut : série par rang `chartSeriesColors(Palette)` (`ink`, `accent`, deux gris, `a1`, `a2`, `a3`), comme la maquette.
- Défauts trouvés en capture et corrigés :
  - Tendance : barres pastel sur carte pastel, devenues `ink` 35 % / `ink` ;
  - Tendance : ligne budget et hachure invisibles. La pile n'avait pas de hauteur fixe et le `CustomPaint` de la hachure avait une largeur nulle ; corrigé par l'orchestrateur ;
  - légende : un libellé trop long prend toute la largeur ;
  - Catégories : la colonne montant s'ajuste à son contenu.
- Consider retenus et appliqués : pas de ligne budget quand le budget vaut 0.
- Consider laissés : correctif de débordement de l'en-tête de l'accueil (`PeriodButton`, `Flexible` + ellipse) inclus dans ce ticket, car il bloquait ses tests.

## Answer

- Catégories : carte blanche « Répartition des dépenses », donut 150 aux couleurs de série par rang (`chartSeriesColors`, réutilisable), légende en lignes (pastille, nom avec ellipse, %, montant w600) ; les lignes de catégories gardent leur couleur.
- Saison : carte `a2` « Saisonnalité · <années> », chiffres pour les mois prévus et les écarts marqués (≥ 1,15 ou ≤ 0,95), ligne du mois moyen, légende à 3 repères, explication ; sans historique, message.
- Tendance : carte `a3` « 6 derniers mois · juin → nov. 2026 », barres `ink` 35 % (passé) et `ink` (en cours), part prévue hachurée, ligne budget en tirets (absente à 0), valeur sous chaque mois (« — » sans donnée), légende Réel / Prévu d'ici fin <mois> / Budget ; sans historique, message.
- `ChartLegend` : un item trop long prend toute la largeur, aucun libellé tronqué.
- Hors périmètre mais nécessaire : débordement de 31 px de l'en-tête de l'accueil à 360 dp corrigé (`PeriodButton`).
- Vérifié : `just test-summary` 869 réussis (baseline 851) ; `just e2e-summary` 39 réussis ; lint propre ; captures Pastel et Océan, avec et sans historique, comparées à la maquette.
