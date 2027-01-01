# Statistiques › Personnes : les dépenses du compte joint par personne

Status: resolved
Type: task
Blocked by: Y02
UI: oui

Spec : `.scratch/archived/stats/spec-people.md` (toutes les sections). Maquette : `docs/product/maquette/index.html`, `?screen=stats&tab=who` (bloc `tab.who`).

## À faire

- **Domaine** (`lib/domain/stats/`, pur) : à partir des opérations d'un compte joint, de ses deux personnes et de `today`, les 6 derniers mois avec les dépenses de « Moi », de l'autre et à préciser ; pour un mois, le détail par catégorie et les dépenses à préciser, de la plus récente à la plus ancienne. Réutiliser `expenseCents` et `jointPeopleOf`.
- **Application** : `StatsTab.people` ; un provider pour les données de l'onglet, un pour le compte joint affiché, un pour le mois choisi. Attribuer une personne passe par `updateTransaction`, avec `accounts` pour que les deux personnes soient enregistrées si le compte n'en a pas encore.
- **UI** : `lib/ui/screens/stats/people_tab.dart`, l'onglet conditionnel dans `stats_tab_bar.dart`, le cas Personnes dans `stats_filter.dart`. Réutiliser `PersonDot` et `niceTicks`.
- Textes fr et en. `Semantics` : chaque mois est un bouton, `selected` ou non, annoncé « Juin : Sam 190 €, Léa 140 €, À préciser 90 € » ; les boutons d'attribution, « Cinéma : fait par Léa ».

## Critères d'acceptation

- [x] Sans compte joint, l'onglet Personnes est absent. Avec un compte joint, il est entre Catégories et Épargne.
- [x] Onglet Personnes affiché, puis le mode joint désactivé : Statistiques revient sur Évolution, sans erreur.
- [x] Le bouton de l'en-tête affiche le compte joint, même si l'accueil est filtré sur un autre compte ; de retour sur Évolution, le filtre d'avant est inchangé.
- [x] Avec deux comptes joints, la feuille ne liste qu'eux, et en choisir un change les chiffres de l'onglet seulement.
- [x] La somme des parts d'un mois égale le total du même mois dans Tendance, filtré sur ce compte. Revenus et virements ne comptent pas, même avec une personne.
- [x] Une dépense sans personne, ou avec une personne étrangère au compte, est À préciser.
- [x] Une personne sans dépense reste affichée à 0,00 € ; À préciser à zéro n'est pas affiché.
- [x] Toucher « Léa » sur une dépense à préciser l'ajoute à sa part et la retire de la liste ; « Annuler » revient à l'état d'avant. Une opération liée à la banque ne demande pas de confirmation.
- [x] Plus de 3 dépenses à préciser : 3 affichées, « Voir les N autres » affiche le reste.
- [x] Toucher un mois passé change le total, les parts, les dépenses à préciser et les catégories.
- [x] Un mois sans dépense affiche 0,00 € et 0 %, sans erreur ni division par zéro.
- [x] Prénoms vides : « Moi » et « L'autre ». Après un partage, « Moi » est la personne de ce téléphone.
- [x] Pas de débordement à 320 dp, ni à 360 dp avec un facteur de texte de 1,3, avec des prénoms longs.
- [x] Textes en anglais.
- [x] E2E : Statistiques › Personnes, attribuer une dépense à l'autre personne, voir sa part augmenter, puis choisir un mois passé.

## Pistes pour les seams

- Clés proposées : `stats.tab.people`, `stats.people.total`, `stats.people.row.<me|other|unset>`, `stats.people.assign.<transactionId>.<me|other>`, `stats.people.more`, `stats.people.month.<yyyy-MM>`, `stats.people.category.<categoryId>`, `stats.filter.joint.<accountId>`.
- `DemoData` n'a ni personne ni `personId` (`v1.json` inchangé) : tout y est À préciser. Les tests posent leurs personnes avec `test/helpers/joint_fixtures.dart`.
- Les chiffres de la maquette sont fictifs, et elle ne liste les dépenses à préciser que pour novembre : l'app le fait pour chaque mois.
- Le sixième onglet décale Épargne, Saison et Tendance : des tests existants qui font défiler la barre peuvent être à revoir.

## Baseline

`just test-summary` : +1909 ~1, All tests passed!

## Seams

- **Fonctions pures de `lib/domain/stats/`** : les 6 mois par personne, le détail par catégorie et les dépenses à préciser d'un mois, `today` en paramètre. Attrape les règles de calcul (revenus, virements, personne étrangère au compte, mois vide, somme égale à Tendance, ordre) ; rate l'écran et l'écriture.
- **Écran Statistiques en test widget** (`pumpApp`, `DemoData`, `joint_fixtures.dart`, base en mémoire), par les `Key` du ticket, les textes et `Semantics`. Attrape : onglet conditionnel et retour sur Évolution, feuille des comptes joints et filtre de l'accueil intact, attribution et annulation (y compris opération liée à la banque et compte sans personnes enregistrées), « Voir les N autres », choix du mois, prénoms vides, débordements, anglais. Rate le rendu au pixel.
- **E2E `integration_test/`** : le parcours du dernier critère, sur l'app complète.

## Red

- Fichiers de test : `test/domain/stats/people_test.dart` (nouveau), `test/ui/screens/stats/people_test.dart` (nouveau), `integration_test/stats_people_test.dart` (nouveau), `test/ui/screens/stats/stats_filter_tabs_test.dart` (sixième onglet), `integration_test/stats_trend_test.dart` (`ensureVisible` avant de toucher Tendance ; passe déjà)
- Lancer : `timeout 120 flutter test test/domain/stats/people_test.dart test/ui/screens/stats/people_test.dart test/ui/screens/stats/stats_filter_tabs_test.dart` puis `just e2e-file stats_people`
- En échec : 33 tests, une ligne chacun :
  - peopleMonths: the 6 months ending with today, oldest first — `people_spending.dart` absent (compilation)
  - peopleMonths: months cross the year boundary — idem
  - peopleMonths: me, the other and unset; income and transfers are left out, a person foreign to the account is unset — idem
  - peopleMonths: « me » is the person of this phone — idem
  - peopleMonths: each total is the one of the Trend tab for the same account — idem
  - peopleDetail: categories of the month, biggest first, split by person — idem
  - peopleDetail: unset expenses of the month, newest first — idem
  - peopleDetail: a past month — idem
  - peopleDetail: a month without expense is empty — idem
  - tab sits between Catégories and Épargne — `stats.tab.people` absent
  - tab absent without a joint account, and Évolution comes back when the mode is turned off on it — `stats.tab.people` absent
  - account shown the joint one, leaving the filter of the home alone — `stats.tab.people` absent
  - account shown with two joint accounts, the sheet lists only them and the choice changes the tab alone — `stats.tab.people` absent
  - shares total, one row per person and what is left to set — `stats.tab.people` absent
  - shares a person without expense stays at 0, « À préciser » at zero is hidden — `stats.tab.people` absent
  - shares after a share, « Moi » is the person of this phone — `stats.tab.people` absent
  - shares without names, « Moi » and « L'autre » — `stats.tab.people` absent
  - who made it 3 unset expenses, the most recent, then the others — `stats.tab.people` absent
  - who made it one unset expense: singular question, no « more » — `stats.tab.people` absent
  - who made it tapping a name on a bank-linked expense sets it at once; « Annuler » restores it — `stats.tab.people` absent
  - who made it on an account without stored persons, both are saved — `stats.tab.people` absent
  - who made it the buttons say what they assign — `stats.tab.people` absent
  - months 6 months, each a button announcing its amounts, the chosen one selected — `stats.tab.people` absent
  - months tapping a past month changes the total, the shares, the unset expenses and the categories — `stats.tab.people` absent
  - months a month without expense shows 0,00 € and 0 % — `stats.tab.people` absent
  - categories biggest first, with each person's amount, zero shares left out — `stats.tab.people` absent
  - layout and language no overflow at 320.0 dp x1.0 with long names — `stats.tab.people` absent
  - layout and language no overflow at 360.0 dp x1.3 with long names — `stats.tab.people` absent
  - layout and language English — `stats.tab.people` absent
  - tabs no overflow at 320.0 dp x1.0; Tendance is reached by scrolling… — `stats.tab.people` absent
  - tabs no overflow at 360.0 dp x1.3; Tendance is reached by scrolling… — `stats.tab.people` absent
  - tabs full labels, in order, with an icon each — onglet « Personnes » absent
  - E2E Statistiques → Personnes → attribuer une dépense à l'autre → sa part augmente → mois passé — `stats.tab.people` absent

## Green

- Fichiers : `lib/domain/stats/people_spending.dart`, `lib/application/people_stats.dart`, `lib/ui/screens/stats/people_tab.dart` (nouveaux) ; `lib/application/navigation.dart`, `lib/ui/screens/stats/{stats_screen,stats_tab_bar,stats_filter}.dart`, `lib/ui/widgets/done_by.dart`, `lib/l10n/*`
- Changement : onglet Personnes (parts par mois et par catégorie, attribution avec « Annuler », choix du mois et du compte joint). La barre d'onglets ne recentre plus l'onglet touché que s'il est coupé : sinon Épargne poussait Évolution hors écran à 800 dp.
- Suite : 1928 réussis, 1 ignoré, 10 échoués (baseline 1909 réussis, 1 ignoré, 0 échoué). Les tests rouges du ticket passent, `just e2e-file stats_people` et `just lint` aussi.
- Questions ouvertes : les 10 échecs (`trend_test.dart` 2, `trend_legend_test.dart` 7, `stats_conformity_test.dart` 1) touchent « Tendance », sortie des 800 dp avec le sixième onglet ; il leur manque `ensureVisible` + `pumpAndSettle` avant le toucher (vérifié sur des copies temporaires, supprimées : les trois fichiers passent). Tests non modifiés : à corriger côté red.
- Questions ouvertes : rendu non comparé visuellement à la maquette (tests widget et E2E seulement).

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - `lib/application/people_stats.dart:109-130`, `lib/ui/screens/stats/people_tab.dart:71-86` — confirmé, à traiter en premier : `setDoneBy` réécrit toute l'opération depuis l'instantané d'avant l'attribution. « Annuler » écrase donc un changement arrivé entre-temps (édition, partage, rapprochement bancaire : `source` et `bankReference` perdus), lève `FixedByBank` si le montant a changé, ou `TransactionNotFound` si elle est supprimée (erreur non capturée). Fenêtre courte (4,5 s). Suggestion : recevoir l'id, relire dans `repository.inTransaction`, ne changer que `personId`, ignorer une opération disparue.
  - `lib/ui/widgets/done_by.dart:9-10` — confirmé : doc en double ; supprimer la ligne 9.
  - `lib/ui/screens/stats/people_tab.dart:380` — code dupliqué : troisième peintre de hachures (`trend_tab.dart`, `savings_tab.dart`) ; en faire un widget partagé.
  - `lib/ui/screens/stats/people_tab.dart:601-608` — échelle du graphique calculée dans l'écran ; les règles la préfèrent en fonction pure testée (`*_logic.dart`).
  - `lib/ui/screens/stats/people_tab.dart:38,78` — la recherche « personne moi / autre » est dupliquée ; porter l'id de la personne dans `_Who`.
  - `lib/ui/screens/stats/people_tab.dart` (917 lignes) — les trois cartes pourraient avoir chacune leur fichier.

## Answer

- **Construit** : onglet Statistiques › Personnes (`people_tab.dart`), calculs purs dans `lib/domain/stats/people_spending.dart`, providers et `setDoneBy` dans `lib/application/people_stats.dart`. L'onglet n'existe qu'avec un compte joint ; son choix de compte ne touche pas au filtre de l'accueil.
- **Décisions** : `setDoneBy` relit l'opération et ne change que la personne, sinon « Annuler » écrasait un changement arrivé entre-temps (trouvé avant et pendant la review ; `test/application/people_stats_test.dart`). Toucher un onglet déjà visible en entier ne recentre plus la barre.
- **Tests existants adaptés** : `trend_test`, `trend_legend_test`, `stats_conformity_test` et `integration_test/stats_trend_test` font défiler la barre avant de toucher Tendance, que le sixième onglet sort des 800 dp.
- **Corrigé après capture** : repère du haut coupé dans « Mois par mois », signe moins des dépenses à préciser.
- **Vérifié** : suite +1940 ~1 (baseline +1909 ~1) ; `just lint` propre ; E2E 55 fichiers, 66 tests, en trois copies parallèles, puis `stats_people` et `stats` relancés après les deux corrections d'affichage ; capture comparée à la maquette.
- Restes facultatifs : `.scratch/FOLLOWUPS.md`, ligne T07.
