# Statistiques : onglets défilants et filtre dans l'en-tête

Status: claimed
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

- [ ] À 320 dp de large, et à 360 dp avec un facteur de texte de 1,3 : pas de débordement ; chaque onglet garde son libellé en entier ; on atteint « Tendance » en faisant défiler la barre, et toucher « Tendance » la fait défiler jusqu'à le montrer en entier.
- [ ] Sous la barre d'onglets, il n'y a plus de ligne de pastilles : le contenu de l'onglet vient directement après.
- [ ] Évolution, filtre « Tous les comptes » : le bouton affiche « Tous les comptes ». Feuille › Joint : la feuille se ferme, le bouton affiche « Compte joint » (nom complet), le total d'Évolution est celui du compte joint, et l'accueil est lui aussi filtré sur Joint.
- [ ] Le filtre suit l'onglet : Joint choisi sur Évolution est toujours là sur Catégories, Saison et Tendance.
- [ ] Onglet Épargne : le bouton affiche « Tous les comptes » (le mode, pas le compte joint choisi avant). Feuille › Comptes d'épargne : le graphique passe en « Versé sur l'épargne ». Retour sur Évolution : le bouton réaffiche le compte joint, filtre inchangé.
- [ ] La feuille montre le solde de chaque compte, et le rond plein est sur le choix en cours.
- [ ] Anglais : « Accounts shown », « Savings based on », « All accounts », « Savings accounts ».
- [ ] E2E (`integration_test/stats_test.dart`, mis à jour) : Statistiques › filtre › Joint, puis onglet Épargne › filtre › Comptes d'épargne › Par année : les barres et le détail s'affichent.

## Pistes pour les seams

- Clés proposées : `stats.tab.<evolution|categories|savings|season|trend>`, `stats.filter` (bouton de l'en-tête), `stats.filter.account.<all|accountId>` et `stats.filter.savings.<all|savings>` (lignes de la feuille).
- Tests existants à revoir : `test/ui/screens/stats/stats_conformity_test.dart` (« the four chips are under the tabs » et les tests de couleur de `stats.accountChip.*`), `test/ui/screens/stats/savings_test.dart` (pastilles `stats.savings.mode.*`, absence de `stats.accountChip.*` sur l'onglet), `integration_test/stats_test.dart` (tap sur `stats.accountChip.acc-joint`, `stats.savings.mode.savings`). Ce que ces tests vérifiaient (filtre partagé avec l'accueil, mode d'épargne indépendant du filtre) reste vrai ; seul le chemin pour faire le choix change.
- Les tests qui touchent un onglet par son texte (`find.text('Tendance')`) doivent d'abord le faire défiler pour le rendre visible, ou passer par la clé.

## Baseline

`just test-summary` : +1330 −1. Le test en échec, `test/ui/screens/settings/connect_bank_test.dart` « home alerts 7 days before the end of the access », sort du périmètre de ce ticket.

## Seams

- **Écran Statistiques en test widget** (`pumpApp`, `DemoData`, surface de 320 dp, et de 360 dp avec un facteur de texte de 1,3), par les onglets (`stats.tab.<…>`, `Semantics` d'onglet sélectionné), le bouton `stats.filter` et les lignes de la feuille (`stats.filter.account.<all|id>`, `stats.filter.savings.<all|savings>`). Il attrape : pas de débordement, libellés entiers, onglet rendu visible quand on le choisit, plus de pastilles, libellé du bouton selon l'onglet, filtre partagé avec l'accueil et conservé d'un onglet à l'autre, mode d'épargne indépendant du filtre, soldes dans la feuille, textes en anglais. Il ne vérifie pas le rendu au pixel près.
- **E2E `integration_test/stats_test.dart`** (mis à jour) : Statistiques › filtre › Joint, puis Épargne › filtre › Comptes d'épargne › Par année, sur l'app complète.
