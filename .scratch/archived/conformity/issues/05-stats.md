# Conformité : Statistiques

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md`. Maquette : bloc `STATS` (`?screen=stats`, quatre onglets). Code : `lib/ui/screens/stats/`.

## Écarts constatés

- **Filtre de comptes absent** : la maquette a, sous les onglets, une ligne de pastilles « Tous les comptes / Courant / Joint / Livret A » (comme l'accueil, `AccountPill`) qui filtre les statistiques (`accountFilterProvider`, partagé avec l'accueil). L'app ne l'a pas.
- Évolution :
  - tuiles « vs moyenne 3 mois » et « vs novembre 2025 » : blanches (`p.card`) dans la maquette, pastel (`a2`, `a3`) dans l'app ;
  - « Dépenses par jour » : la maquette dessine des barres en **pilule fine** (largeur 14, rayon plein) sur une piste claire (blanc 60 %), remplissage `ink`, jour en cours `p.accent`, valeur au-dessus de chaque barre (10, 600), sous-titre « 7 derniers jours » à droite du titre ; l'app dessine des barres larges grises sans piste ni sous-titre.
- Catégories : liste sous le donut : la maquette met **toutes** les catégories dans **une** carte blanche (lignes séparées par un filet), chaque ligne : icône de la catégorie dans un cercle au ton, nom, pastille d'évolution « +8 % vs oct. » (fond `a3` si hausse, `a2` si baisse, `p.bg` si 0 %), montant à droite, jauge (hauteur 6, piste `line`, remplissage `ink`) puis « Budget 650 € · reste 123,10 € » (10, `#66666E`). L'app : une carte par catégorie, une pastille de couleur au lieu de l'icône, pas d'évolution ni de jauge ; les catégories sans dépense (Divers) manquent.
- Saison :
  - titre de section « Habitudes annuelles détectées » (et non « Habitudes annuelles ») ;
  - sous le graphique, deux tuiles blanches « Décembre prévu » et « Décembre 2025 » (mois suivant : prévision et même mois de l'an dernier) ;
  - liste des habitudes dans une carte blanche, ligne : icône calendrier dans un cercle `a3`, « Black Friday · ~120 € », « 27–30 nov. · Courant », historique par année, interrupteur et corbeille ; puis « 1 habitude supprimée » repliable ; puis la note explicative (11, `#55555D`) sous la carte ;
  - avec un historique insuffisant, le message de U10 reste, mais la section des habitudes garde son titre et affiche « Aucune habitude détectée pour l'instant » au lieu d'un vide.
- Tendance : carte « Comment est calculée la prévision ? » : titre en petit gris (11, `#66666E`) et texte en `ink` (13, 500), avec le texte de la maquette (« Dépenses déjà passées + moyenne journalière des dépenses variables (3 derniers mois) × jours restants × coefficient saisonnier du mois (mêmes mois des années précédentes) + habitudes annuelles détectées + prélèvements et virements programmés. ») ; l'app a un titre gras et un texte gris différent.

Hors périmètre : le manque d'historique de `DemoData` (Saison et Tendance affichent « Pas encore assez d'historique », les « vs » affichent « – ») est une question de données, pas de mise en page.

## Critères d'acceptation

- [x] Pastilles de comptes sous les onglets, sur les quatre onglets ; choisir « Joint » filtre les chiffres (total d'Évolution, donut) et le filtre est le même que celui de l'accueil.
- [x] Évolution : tuiles « vs » blanches ; « Dépenses par jour » en pilules avec piste, valeur au-dessus, aujourd'hui en `accent`, sous-titre « 7 derniers jours ».
- [x] Catégories : une carte, toutes les catégories de dépense actives (y compris à 0 €), icône, évolution vs mois précédent, jauge, budget et reste.
- [x] Saison : titre « Habitudes annuelles détectées », tuiles du mois suivant, lignes d'habitude comme la maquette, message quand il n'y en a pas.
- [x] Tendance : carte d'explication au style et au texte de la maquette.
- [x] Les tests T01–T04, G04, G05, U10, U11 passent (adaptés si un texte change volontairement) ; E2E : la suite passe.

## Baseline

`flutter test` : ~1188 tests verts (après C04), plus l'instable connu `account_budget_test`.

## Seams

- **Écran Statistiques en test widget** (`pumpApp`, `DemoData` et, pour Saison / Évolution / Catégories, un historique synthétique écrit par les helpers existants des tests T01–T04 / U10–U11) par les textes, les clés existantes et de nouvelles clés (`stats.accountChip.<id>`, `stats.daily.bar.<i>`, `stats.categoryRow.<id>`, `stats.nextMonth.forecast`, `stats.nextMonth.lastYear`) : attrape les pastilles de comptes sur les quatre onglets et le filtre partagé avec l'accueil, tuiles « vs » blanches, barres en pilule avec valeur et sous-titre, carte unique des catégories (icône, évolution, jauge, budget, catégories à 0 €), titre et tuiles de Saison, message sans habitude, carte d'explication de Tendance ; rate le rendu exact.
- **E2E `integration_test/stats_test.dart`** (nouveau ou existant) : Statistiques › pastille Joint › le total change.

## Red

- Fichiers de test : `test/ui/screens/stats/stats_conformity_test.dart`, `integration_test/stats_test.dart`
- Lancer : `flutter test test/ui/screens/stats/stats_conformity_test.dart` ; `just e2e-file stats`
- En échec : 26 tests (25 widget + 1 E2E), tous sur une clé ou un texte manquant :
  - pastilles `stats.accountChip.<all|id>` sur les 4 onglets (4 tests), sélection ink/card et filtre partagé, total Évolution Joint 310 €, donut Joint 310 €, filtre choisi à l'accueil (4 tests) ;
  - Évolution : tuiles « vs » `card` (a2/a3 aujourd'hui), « 7 derniers jours », barres `stats.daily.bar.<i>` (pilule 14, piste, ink/accent, valeur) ;
  - Catégories : `stats.categoryList`, `stats.categoryRow.<id>` (+ `.icon`, `.delta`, `.gauge`, `.gaugeFill`), Divers à 0 €, évolution « vs oct. » a3/a2/bg, jauge, budget (6 tests) ;
  - Saison : titre « détectées », tuiles `stats.nextMonth.forecast|lastYear`, carte `stats.season.habitList` + ligne, note `stats.season.note`, « 1 habitude supprimée » dans la carte, `stats.season.noHabits` ;
  - Tendance : `stats.trend.explain` (style et texte maquette) ;
  - E2E : pastille `stats.accountChip.acc-joint` absente.

## Green

- Fichiers : `lib/ui/screens/stats/{stats_screen,evolution_tab,categories_tab,season_tab,trend_tab}.dart`, `lib/application/stats.dart`, `lib/domain/stats/category_breakdown.dart`, `lib/domain/forecast/next_month_forecast.dart` (nouveau), `lib/l10n/app_{fr,en}.arb` (+ génération)
- Changement : pastilles de comptes (`AccountPill`, filtre partagé) sous les onglets ; Évolution : tuiles blanches, barres en pilule sur piste, sous-titre ; Catégories : carte unique (icône, pastille d'évolution, jauge, budget) avec `categoryBreakdown(includeEmpty:)` et `categoryRowsProvider` ; Saison : titre, tuiles du mois suivant (`nextMonthForecast` = moyenne variable x jours x coefficient, et même mois N-1), habitudes dans une carte, note, « aucune habitude » ; Tendance : carte d'explication au texte de la maquette.
- Suite : 1 208 réussis, 3 échoués en tests existants (voir ci-dessous) + `no_dark_cards_test` Sync (échoue aussi sans mes changements) ; 26/26 rouges verts, `just lint` propre, `just e2e-file stats` vert.
- Questions ouvertes : `test/ui/screens/stats/season_test.dart` lignes 98 et 176 cherchent `find.text('Black Friday')` (devenu « Black Friday · ~120 € », voulu par le ticket) ; pas d'autre test à adapter.

## Review

- Verdict : fix first
- Must fix : `test/domain/forecast/` — aucun test de `nextMonthForecast` (règles : domaine testé en littéraux) ; `test/ui/screens/stats/stats_conformity_test.dart:470` — la tuile « Décembre prévu » n'est vérifiée que par une regex `\d[\d ]* €`, donc une formule fausse (jours, coefficient) passerait au vert — ajouter `next_month_forecast_test.dart` (ex. moyenne 1 000 c, décembre 31 j, coef 1,2 → 37 200 c ; coef 1 ; arrondi) et si possible une valeur littérale dans le test widget.
- Consider : `lib/domain/forecast/next_month_forecast.dart` — formule cohérente avec la part variable de `month_forecast.dart:101` (même moyenne 3 mois × jours × coefficient, même arrondi), mais sans habitudes ni prélèvements programmés du mois suivant, alors que la carte Tendance annonce les inclure ; à assumer (« prévu » = part variable) ou à documenter ; `lib/application/stats.dart:260` — `spentThroughDay(..., 31)` pour « tout le mois » est un nombre magique ; `lib/ui/screens/stats/season_tab.dart:~190` — `Padding(padding: EdgeInsets.zero)` inutile (mettre la clé sur le Text) ; `season_tab.dart` — `_Tile` dupliquerait les tuiles « vs » d'Évolution si elles sont similaires.

## Answer

- Statistiques d'après la maquette, quatre onglets : pastilles de comptes (`stats.accountChip.*`) sous les onglets, filtre partagé avec l'accueil (`accountFilterProvider`).
- Évolution : tuiles « vs » blanches ; « Dépenses par jour » en pilules de 14 sur piste, valeur au-dessus, aujourd'hui en `accent`, sous-titre « 7 derniers jours ».
- Catégories : une carte (`stats.categoryList`) avec toutes les catégories de dépense actives, y compris à 0 € : icône, évolution vs mois précédent, jauge, budget et reste (`categoryBreakdown(includeEmpty:)`).
- Saison : titre « Habitudes annuelles détectées », tuiles « Décembre prévu » et « Décembre 2025 », habitudes dans une carte (« Black Friday · ~120 € »), note, message « Aucune habitude détectée pour l'instant ».
- « Décembre prévu » = `nextMonthForecast` : moyenne journalière des dépenses variables (3 mois) × jours du mois suivant × coefficient saisonnier (même part variable que la prévision du mois). Sans habitudes ni paiements programmés du mois suivant : voir FOLLOWUPS.
- Tendance : carte d'explication au style et au texte de la maquette.
- Anciennes clés (`stats.dayBar.*`, `stats.categories.row.*`, `stats.categories.delta.*`) gardées.
- Tests : `season_test` et `no_dark_cards_test` adaptés (libellé d'habitude, en-tête de Synchro de C04) ; test de domaine `next_month_forecast_test.dart` ajouté par l'orchestrateur (demande de la review).
- Vérifié : conformity 25/25 ; `test/ui/screens/stats` 101 verts ; suite complète (green) 1208 + échecs corrigés + instables connus (`account_budget_test`, `annual_habits_test` vert seul) ; `just lint` propre ; `just e2e-file stats` vert.
