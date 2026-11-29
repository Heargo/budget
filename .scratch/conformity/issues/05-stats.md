# Conformité : Statistiques

Status: claimed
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

- [ ] Pastilles de comptes sous les onglets, sur les quatre onglets ; choisir « Joint » filtre les chiffres (total d'Évolution, donut) et le filtre est le même que celui de l'accueil.
- [ ] Évolution : tuiles « vs » blanches ; « Dépenses par jour » en pilules avec piste, valeur au-dessus, aujourd'hui en `accent`, sous-titre « 7 derniers jours ».
- [ ] Catégories : une carte, toutes les catégories de dépense actives (y compris à 0 €), icône, évolution vs mois précédent, jauge, budget et reste.
- [ ] Saison : titre « Habitudes annuelles détectées », tuiles du mois suivant, lignes d'habitude comme la maquette, message quand il n'y en a pas.
- [ ] Tendance : carte d'explication au style et au texte de la maquette.
- [ ] Les tests T01–T04, G04, G05, U10, U11 passent (adaptés si un texte change volontairement) ; E2E : la suite passe.

## Baseline

`flutter test` : ~1188 tests verts (après C04), plus l'instable connu `account_budget_test`.

## Seams

- **Écran Statistiques en test widget** (`pumpApp`, `DemoData` et, pour Saison / Évolution / Catégories, un historique synthétique écrit par les helpers existants des tests T01–T04 / U10–U11) par les textes, les clés existantes et de nouvelles clés (`stats.accountChip.<id>`, `stats.daily.bar.<i>`, `stats.categoryRow.<id>`, `stats.nextMonth.forecast`, `stats.nextMonth.lastYear`) : attrape les pastilles de comptes sur les quatre onglets et le filtre partagé avec l'accueil, tuiles « vs » blanches, barres en pilule avec valeur et sous-titre, carte unique des catégories (icône, évolution, jauge, budget, catégories à 0 €), titre et tuiles de Saison, message sans habitude, carte d'explication de Tendance ; rate le rendu exact.
- **E2E `integration_test/stats_test.dart`** (nouveau ou existant) : Statistiques › pastille Joint › le total change.

## Red

## Green

## Review

## Answer
