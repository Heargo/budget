# Statistiques : onglets défilants et filtre dans l'en-tête

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../../archived/stats/spec.md`. Maquette : Statistiques (`docs/product/maquette/index.html`, bloc `STATS` et feuille `FILTRE DES STATISTIQUES`). Code : `lib/ui/screens/stats/stats_screen.dart`.

## Pourquoi

Retour d'usage : le haut de l'écran est trop chargé. Cinq onglets tiennent dans un `SegmentedToggle` de la largeur de l'écran (« Catégories » touche les bords à 390 dp et déborde en dessous de 360 dp), avec en dessous une deuxième ligne de pastilles de comptes. Sur l'onglet Épargne, cette ligne change de sens sans le dire : elle choisit alors le mode de calcul.

## À faire

- **Onglets** : à la place du `SegmentedToggle`, une barre d'onglets qui défile horizontalement (`TabBar(isScrollable: true)` ou équivalent). Chaque onglet a son icône (Évolution : courbe montante, Catégories : camembert, Épargne : tirelire ou coffre, Saison : calendrier, Tendance : barres) et son libellé en entier, en 14. L'onglet actif est en `ink`, w600, souligné par un trait de 3 en `ink` ; les autres sont gris (`#66666E`), w500. Un filet `line` sous la barre, qui va jusqu'aux bords de la feuille. Un dégradé vers `p.bg` sur le bord droit indique qu'il y a d'autres onglets. Choisir un onglet le fait défiler pour qu'il soit visible en entier (centré si possible). L'ordre ne change pas : Évolution, Catégories, Épargne, Saison, Tendance.
- **Filtre dans l'en-tête** : le texte centré « Tous les comptes · nov. 2026 » devient un bouton pilule (fond blanc à 12 % sur `ink`, texte blanc 13 w500, chevron vers le bas, hauteur 44, coupé avec « … » s'il est trop long). Il affiche le choix en cours. Le mois disparaît de l'en-tête : les cartes affichent déjà leurs dates.
- **Feuille du filtre** (`BottomSheetScaffold`, comme la feuille Période affichée), contextuelle à l'onglet :
  - Évolution, Catégories, Saison, Tendance : titre « Comptes affichés ». Lignes : « Tous les comptes » (« Tous les comptes réunis »), puis chaque compte, nom complet avec « Solde 1 234,56 € » en dessous. Choisir une ligne met à jour `accountFilterProvider`, toujours partagé avec l'accueil, puis ferme la feuille.
  - Épargne : titre « Épargne calculée sur ». Lignes : « Tous les comptes » (« Revenus − dépenses, quel que soit le compte ») et « Comptes d'épargne » (« Ce qui a vraiment été versé sur l'épargne »). Choisir une ligne appelle `savingsViewProvider.setMode` (la sélection revient sur la période en cours, comme aujourd'hui) puis ferme la feuille. Le filtre de comptes n'est ni lu ni modifié.
  - Chaque ligne : 56 de haut minimum, libellé 14 (w600 si choisi, sinon w500), sous-libellé 11 `#66666E`, rond de sélection à droite (plein `ink` si choisi), lignes séparées par un filet, le tout dans un bloc `p.bg` arrondi à 20.
- **Suppression** : la ligne de pastilles sous les onglets (`stats.accountChip.*`) et `_SavingsModePills` disparaissent. `AccountPill` reste, l'accueil s'en sert.
- Libellés fr / en. `Semantics` : la barre est une liste d'onglets, chaque onglet est `selected` ou non ; le bouton du filtre est annoncé « Comptes affichés : Joint. Changer » (sur Épargne : « Épargne calculée sur : Comptes d'épargne. Changer ») ; les lignes de la feuille sont des choix exclusifs, avec leur état coché.

## Critères d'acceptation

- [x] À 320 dp de large, et à 360 dp avec un facteur de texte de 1,3 : pas de débordement ; chaque onglet garde son libellé en entier ; on atteint « Tendance » en faisant défiler la barre, et toucher « Tendance » la fait défiler jusqu'à le montrer en entier.
- [x] Sous la barre d'onglets, il n'y a plus de ligne de pastilles : le contenu de l'onglet vient directement après.
- [x] Évolution, filtre « Tous les comptes » : le bouton affiche « Tous les comptes ». Feuille › Joint : la feuille se ferme, le bouton affiche « Compte joint » (nom complet), le total d'Évolution est celui du compte joint, et l'accueil est lui aussi filtré sur Joint.
- [x] Le filtre suit l'onglet : Joint choisi sur Évolution est toujours là sur Catégories, Saison et Tendance.
- [x] Onglet Épargne : le bouton affiche « Tous les comptes » (le mode, pas le compte joint choisi avant). Feuille › Comptes d'épargne : le graphique passe en « Versé sur l'épargne ». Retour sur Évolution : le bouton réaffiche le compte joint, filtre inchangé.
- [x] La feuille montre le solde de chaque compte, et le rond plein est sur le choix en cours.
- [x] Anglais : « Accounts shown », « Savings based on », « All accounts », « Savings accounts ».
- [x] E2E (`integration_test/stats_test.dart`, mis à jour) : Statistiques › filtre › Joint, puis onglet Épargne › filtre › Comptes d'épargne › Par année : les barres et le détail s'affichent.

## Pistes pour les seams

- Clés proposées : `stats.tab.<evolution|categories|savings|season|trend>`, `stats.filter` (bouton de l'en-tête), `stats.filter.account.<all|accountId>` et `stats.filter.savings.<all|savings>` (lignes de la feuille).
- Tests existants à revoir : `test/ui/screens/stats/stats_conformity_test.dart` (« the four chips are under the tabs » et les tests de couleur de `stats.accountChip.*`), `test/ui/screens/stats/savings_test.dart` (pastilles `stats.savings.mode.*`, absence de `stats.accountChip.*` sur l'onglet), `integration_test/stats_test.dart` (tap sur `stats.accountChip.acc-joint`, `stats.savings.mode.savings`). Ce que ces tests vérifiaient (filtre partagé avec l'accueil, mode d'épargne indépendant du filtre) reste vrai ; seul le chemin pour faire le choix change.
- Les tests qui touchent un onglet par son texte (`find.text('Tendance')`) doivent d'abord le faire défiler pour le rendre visible, ou passer par la clé.

## Baseline

`just test-summary` : +1330 −1. Le test en échec, `test/ui/screens/settings/connect_bank_test.dart` « home alerts 7 days before the end of the access », sort du périmètre de ce ticket.

## Seams

- **Écran Statistiques en test widget** (`pumpApp`, `DemoData`, surface de 320 dp, et de 360 dp avec un facteur de texte de 1,3), par les onglets (`stats.tab.<…>`, `Semantics` d'onglet sélectionné), le bouton `stats.filter` et les lignes de la feuille (`stats.filter.account.<all|id>`, `stats.filter.savings.<all|savings>`). Il attrape : pas de débordement, libellés entiers, onglet rendu visible quand on le choisit, plus de pastilles, libellé du bouton selon l'onglet, filtre partagé avec l'accueil et conservé d'un onglet à l'autre, mode d'épargne indépendant du filtre, soldes dans la feuille, textes en anglais. Il ne vérifie pas le rendu au pixel près.
- **E2E `integration_test/stats_test.dart`** (mis à jour) : Statistiques › filtre › Joint, puis Épargne › filtre › Comptes d'épargne › Par année, sur l'app complète.

## Red

- Fichiers de test : `test/ui/screens/stats/stats_filter_tabs_test.dart` (nouveau, 14 tests) ; mis à jour pour passer par `stats.filter` / `stats.tab.*` : `test/ui/screens/stats/{stats_conformity,savings,stats_header}_test.dart`, `test/ui/screens/dashboard/default_account_test.dart`, `test/ui/screens/settings/default_account_test.dart`, `integration_test/{stats,mockup_conformity,stats_trend,stats_season,stats_chart_values,stats_evolution,delete_habit}_test.dart`
- Lancer : `timeout 120 flutter test test/ui/screens/stats/stats_filter_tabs_test.dart 2>&1 | tail -30` ; E2E : `just e2e-file stats`
- En échec : les 14 tests de `stats_filter_tabs_test.dart` (clés `stats.tab.*`, `stats.filter`, `stats.filter.account.*`, `stats.filter.savings.*` absentes, pastilles encore présentes : débordement 320 dp / 360 dp x1,3, libellés et icônes d'onglets, onglet sélectionné, plus de pastilles, bouton sans le mois, feuille « Comptes affichés » avec soldes et rond coché, filtre conservé d'un onglet à l'autre, filtre venu de l'accueil, libellés Semantics, feuille « Épargne calculée sur » indépendante du filtre, anglais) ; anciens tests réécrits via la feuille (stats_header x2, conformity x3, savings ~12, default_account x3) ; E2E `stats_test` (3) et `stats_trend_test`, mêmes clés manquantes.
- Hypothèses à connaître : solde du joint « Solde 964,10 € » ; bouton « Compte joint » (nom complet) ; libellé Semantics du bouton testé par regex `Comptes affichés : .*[Jj]oint. Changer`.

## Green

- Fichiers : `lib/ui/screens/stats/{stats_screen,stats_tab_bar,stats_filter}.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : barre d'onglets défilante (icône + libellé, soulignement, filet, dégradé droit, `ensureVisible` centré au choix), bouton pilule `stats.filter` dans l'en-tête (sans le mois, Semantics « … Changer »), feuille contextuelle (comptes avec solde, ou mode d'épargne) ; pastilles et `_SavingsModePills` supprimées.
- Suite : 1335 réussis / 4 échoués contre baseline +1330 −1 ; restent rouges 3 tests du ticket (voir questions) et `connect_bank_test` (hors périmètre). Lint propre, aucun fichier de test modifié.
- Questions ouvertes :
  - `stats_filter_tabs_test.dart` « no overflow at 320 dp x1.0 » et « 360 dp x1.3 » : le test touche `stats.tab.trend` sans le faire défiler, or son centre est hors écran (x≈770 sur 320 dp) ; le tap ne touche rien (`warnIfMissed`), donc l'onglet ne défile jamais. Impossible à satisfaire avec cinq libellés entiers et icônes ; le test doit d'abord faire défiler la barre (`drag`/`ensureVisible`).
  - `savings_test.dart` « English tab, pills, units… » attend `find.text('Savings accounts')` dès l'ouverture de l'onglet Épargne, alors que le ticket supprime les pastilles et que le bouton n'affiche que le choix en cours (« All accounts ») : le texte n'est visible qu'une fois la feuille ouverte.

## Review

- Verdict : ship
- Must fix : aucun
- Consider (reportés dans `.scratch/FOLLOWUPS.md`) : pas de conteneur sémantique « liste d'onglets » ; dégradé toujours visible en fin de défilement ; `Map` de libellés et d'icônes reconstruit à chaque `build` ; libellé et titre du filtre calculés deux fois.

## Answer

- Statistiques : une barre d'onglets défilante (`lib/ui/screens/stats/stats_tab_bar.dart`) remplace le `SegmentedToggle`. Icône et libellé entier, soulignement de 3 sous l'onglet actif, filet, dégradé à droite ; toucher un onglet le centre avec `Scrollable.ensureVisible`.
- En-tête : le texte « Tous les comptes · nov. 2026 » devient le bouton pilule `stats.filter` (`lib/ui/screens/stats/stats_filter.dart`), sans le mois. La feuille dépend de l'onglet :
  - « Comptes affichés » : tous les comptes, ou un compte avec son solde ; met à jour `accountFilterProvider`, partagé avec l'accueil.
  - Sur Épargne, « Épargne calculée sur » : `savingsViewProvider.setMode` ; le filtre de comptes n'est pas touché.
- Supprimés : les pastilles `stats.accountChip.*` et `_SavingsModePills`. `AccountPill` reste, l'accueil s'en sert.
- Tests corrigés par l'orchestrateur après green :
  - `stats_filter_tabs_test.dart` (« no overflow ») : le test fait défiler la barre avant de toucher Tendance. Sans ça, son centre est hors écran et le tap ne touche rien.
  - `savings_test.dart` (anglais) : retrait de l'attente « Savings accounts » sans feuille ouverte. Ce texte est vérifié feuille ouverte dans `stats_filter_tabs_test.dart`.
- Vérifié : `just test-summary` +1338 −1 (seul échec : `connect_bank_test`, déjà rouge en baseline) ; `just lint` propre ; `just e2e-summary` 55/55. Pas de capture : aucun test E2E n'appelle `takeScreenshot`.
