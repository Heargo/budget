# Graphique Solde prévu lisible (Comptes)

Status: resolved
Type: task
Blocked by: U10
UI: oui

Spec: `../spec.md` (Lisibilité des graphiques, règles 1 à 4 et 8)

## À faire

- `balance_forecast_card.dart` : carte blanche (plus de `DarkCard`), titre « Solde prévu · <compte> », « 30 jours » à droite, conforme à la maquette (`?screen=accts`).
- Tracé : aire `a1`, trait `ink`, points d'échéance (rentrée `a2`, prélèvement blanc), point bas plein ; ligne 0 € orange si le solde passe sous zéro ; graduations ≥ 10 avec liseré blanc ; plus d'étiquette « Point bas » ni de montant sur la courbe (G06 : la valeur touchée s'affiche dans le bandeau au-dessus du tracé, pas sur la courbe).
- `ChartLegend` (U10) sous l'axe : Solde prévu, Rentrée, Prélèvement, Point bas.
- Tuiles « Dans 30 jours » et « Point bas · <date> » sur fond `bg`, interrupteur des dépenses variables : comme la maquette.
- Vérifier visuellement contre la maquette, palettes Pastel et Océan.

## Critères d'acceptation

- [x] La carte Solde prévu est blanche ; la légende nomme les 4 repères.
- [x] Aucun montant n'est écrit sur la courbe ; toucher un jour affiche toujours son solde (G06) hors du tracé.
- [x] Graduations ≥ 10, lisibles quand la courbe passe dessus.
- [x] E2E : onglet Comptes, voir la légende du solde prévu.

## Baseline

`just test-summary` : 869 tests, All tests passed! (après U11)

## Seams

- **Écran Comptes, carte Solde prévu, en test widget** (`pumpApp`, `DemoData`, `Clock` fixe) par textes, `Key('chart.legend')`, clés existantes de G06 et `Semantics` : carte blanche (plus de `DarkCard` dans la carte Solde prévu), légende Solde prévu / Rentrée / Prélèvement / Point bas, plus de texte « Point bas » ni de montant posé sur la courbe, toucher un jour affiche toujours son solde hors du tracé (G06), tuiles « Dans 30 jours » et « Point bas · <date> ». Rate le rendu peint (graduations ≥ 10 et leur liseré, couleurs des points) : vérifié par capture contre la maquette.
- **E2E `integration_test/`** : onglet Comptes, voir la légende du solde prévu.

## Red

- Fichiers de test : `test/ui/screens/accounts/balance_legend_test.dart` (nouveau), `test/ui/screens/accounts/balance_chart_values_test.dart` (mis à jour : plus de `balance.lowLabel`), `integration_test/balance_legend_test.dart` (nouveau)
- Lancer : `timeout 120 flutter test test/ui/screens/accounts/balance_legend_test.dart test/ui/screens/accounts/balance_chart_values_test.dart` ; `just e2e-file balance_legend`
- En échec : 9 tests, une ligne chacun :
  - balance_legend : « the forecast card is not a dark card » — la carte est encore un `DarkCard`
  - balance_legend : « the card says "30 jours" » — texte absent
  - balance_legend : « the legend names the four marks » — pas de `chart.legend`
  - balance_legend : « the legend is read as a list » — pas de légende sémantique
  - balance_legend : « no "Point bas" text or low amount sits on the curve » — `balance.lowLabel` existe encore
  - balance_chart_values : « no amount is written on the curve... » — `balance.lowLabel` existe encore
  - balance_chart_values : « a balance that goes below 0... » — étiquette −406 € encore sur la courbe
  - balance_chart_values : « turning the variable spending off... » — étiquette arrondie encore sur la courbe (donc doublon du texte attendu)
  - E2E balance_legend : « Comptes: the forecast balance card shows its legend » — pas de `chart.legend`

## Green

- Fichiers : lib/ui/screens/accounts/balance_forecast_card.dart, lib/ui/widgets/chart_legend.dart, lib/domain/stats/axis_ticks.dart (nouveau), test/domain/stats/axis_ticks_test.dart (nouveau), lib/l10n/app_fr.arb, app_en.arb (+ app_localizations*.dart générés)
- Changement : carte blanche avec « 30 jours » (l10n), trait `ink`, aire `a1`, points rentrée `a2` cerclé `ink` / prélèvement `card` cerclé `ink`, point bas plein, plus d'étiquette sur la courbe. Graduations de la maquette via `axisTicks(low, high)` (pur, pas 1/2/5 x 10^n pour ~3 intervalles, un repère à chaque multiple strictement entre bas et haut), texte 10 px avec liseré `card`, grille `ink` 8 %, « 0 € » en négatif sous zéro ; `niceTicks` de l'onglet Évolution (depuis 0, a 1,5 et 3 comme multiples) n'est pas réutilisable. Légende : `ChartLegend` 4 repères, marqueur `outlinedCircle` (fond `card` ou `fill`, « Rentrée » = rond `a2` cerclé `ink`).
- Suite : 878 réussis / 0 échoué (baseline 869) ; lint propre ; aucun fichier de test modifié (un test ajouté). E2E `balance_legend` non lancé, pas de comparaison visuelle.
- Questions ouvertes : aucune

## Review

- Verdict : fix first.
- Must fix traité : la couleur blanche en dur du marqueur `outlinedCircle` (`chart_legend.dart`) passe par la palette (`p.card`). Correction faite par l'orchestrateur.
- Défauts trouvés en capture et corrigés :
  - Axe : il ne portait plus que la graduation du haut (« 4 344 € »), sans échelle lisible. Red a ajouté les tests des graduations rondes, puis green a écrit `axisTicks` (`lib/domain/stats/axis_ticks.dart`, pas de 1/2/5 × 10^n) avec une grille fine.
  - Marqueur « Rentrée » : rond `a2` cerclé `ink`, comme le point du tracé. Correction faite par l'orchestrateur.
- Correction de test faite par l'orchestrateur : le point bas sans dépenses variables tombe le 30 nov., pas le 27 déc.
- Consider laissés :
  - le test de légende sémantique ne vérifie que deux entrées ;
  - `niceTicks` (Évolution, part de 0) et `axisTicks` (Solde prévu, étendue bas–haut) coexistent.

## Answer

- Carte Solde prévu blanche, « Solde prévu · <compte> » et « 30 jours » (l10n), aire `a1`, trait `ink`, points rentrée `a2` et prélèvement `card` cerclés `ink`, point bas plein, ligne 0 € négative sous zéro.
- Plus aucun montant ni « Point bas » sur la courbe ; la valeur touchée reste dans le bandeau de G06 ; le point bas est dans sa tuile.
- Graduations rondes (`axisTicks`, pas 1/2/5 × 10^n, ~3 intervalles) en 10 px avec liseré, grille fine.
- `ChartLegend` : Solde prévu, Rentrée, Prélèvement, Point bas ; nouveau marqueur `outlinedCircle` avec remplissage.
- Vérifié : `just test-summary` 878 réussis (baseline 869) ; `just e2e-summary` 40 réussis ; lint propre ; captures Pastel et Océan comparées à la maquette.
