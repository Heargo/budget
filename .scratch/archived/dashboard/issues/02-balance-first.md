# Accueil : solde en gros, carrousel Par catégorie, À venir en bas

Status: resolved
Type: task
Blocked by: D01
UI: oui

Spec : `../spec-balance-first.md`. Maquette : accueil, carte principale puis glisser vers Par catégorie.

## À faire

- Carte principale : « Reste sur les comptes » / « Reste sur le <compte> » et le solde de l'app en gros (filtre Tous : tous les comptes, épargne comprise) ; en bas, dépensé de la période, « sur <budget> de budget » et l'anneau du budget à droite.
- Supprimer la prévision de fin de mois de la carte (et ce qui ne sert plus qu'à elle dans `monthSummaryProvider`), la ligne de solde masqué (`Key('home.balance')`) et `balance_visibility.dart` (provider, observateur d'arrière-plan, textes l10n devenus inutiles, tests associés).
- Carrousel horizontal accroché, cartes de même hauteur : carte principale, puis Par catégorie (4 premières catégories en lignes compactes, « Tout voir »). Points sous le carrousel, touchables. La place reste prévue pour une 3ᵉ carte (D03).
- « À venir ce mois » déplacé après « Dernières opérations », en bas de page.
- Clés documentées : `home.carousel`, `home.carousel.dot.<0|1|2>`, `home.remaining`, `home.spent`.

## Critères d'acceptation

- [x] Démo au 27/11/2026, filtre Tous : la carte principale montre la somme des soldes de tous les comptes de `DemoData` (Livret A compris) et « 2 042,57 € » dépensés avec l'anneau du budget.
- [x] Filtre Compte courant : « Reste sur le Compte courant » avec son solde, dépensé 1 732,27 €.
- [x] Plus de « Prévision fin de mois » ni de solde masqué sur l'accueil.
- [x] Glisser vers la gauche ⇒ Par catégorie : Logement, Courses, Restaurants, Transport (filtre Tous) ; le 2ᵉ point est actif ; toucher le 1ᵉʳ point revient à la carte principale.
- [x] « À venir ce mois » (Assurance auto −54,20 €) est la dernière section de la page.
- [x] E2E : glisser jusqu'à Par catégorie puis Tout voir ⇒ Statistiques, onglet Catégories.

## Baseline

`flutter test` : +1458 -2, mesuré sur `0b308e5` juste après Q07 ; le code n'a pas changé depuis. Les deux échecs sont déjà présents et hors périmètre : `test/architecture_test.dart` et `test/ui/screens/settings/connect_bank_test.dart` (« home alerts 7 days before the end of the access »).

## Seams

1. **Provider de l'accueil (`monthSummaryProvider` ou équivalent de `lib/application/dashboard/`) dans un `ProviderContainer`** (Drift en mémoire, `DemoData`, `Clock` fixe au 27/11/2026) : le solde des comptes du filtre (Tous = tous les comptes, épargne comprise), le dépensé de la période et le budget. Rate le rendu.
2. **Accueil en test widget** (`pumpApp`, `DemoData`) : « Reste sur les comptes » / « Reste sur le Compte courant » (`home.remaining`), le dépensé (`home.spent`) et l'anneau. Plus de prévision de fin de mois ni de `Key('home.balance')`. Carrousel (`home.carousel`) : glisser vers Par catégorie, avec ses 4 catégories et le 2ᵉ point actif ; toucher `home.carousel.dot.0` ramène à la carte principale. « À venir ce mois » est la dernière section. Rate la navigation réelle.
3. **E2E `integration_test/`** : glisser jusqu'à Par catégorie, puis Tout voir mène à Statistiques › Catégories. Rate les détails de rendu.

## Red

- Fichiers de test : `test/application/dashboard/month_summary_test.dart` (champ `MonthSummary.balance`, assertions de prévision retirées), `test/application/dashboard/shown_period_test.dart` (tests `hasForecast` retirés), `test/ui/screens/dashboard/home_balance_first_test.dart` (nouveau), `test/ui/screens/dashboard/home_screen_test.dart`, `home_period_test.dart`, `home_month_picker_test.dart`, `integration_test/home_carousel_test.dart` (nouveau), `integration_test/home_test.dart` ; supprimés : `test/ui/screens/dashboard/home_balance_tile_test.dart`, `integration_test/home_balance_test.dart`
- Lancer : `timeout 120 flutter test test/application/dashboard test/ui/screens/dashboard` puis `just e2e-file home_carousel`
- En échec : 17 tests
  - month_summary_test.dart — ne compile pas : `MonthSummary.balance` (Money, solde du filtre : 1 153 272 / 214 862 / 96 410 centimes) n'existe pas
  - home_balance_first_test.dart, 9 tests — `home.remaining`, `home.spent`, `home.carousel`, `home.carousel.dot.<i>` absents, « Reste sur les comptes » / « Reste sur le Compte courant » absents, prévision encore affichée, « À venir » encore avant « Dernières opérations » ; l'état actif d'un point est testé par sa largeur (plus large que les inactifs, 18 contre 6 dans la maquette) : la clé du point doit être sur le widget visuel
  - home_screen_test.dart — carte du mois : `home.remaining` absent ; Par catégorie : pas de `home.carousel`
  - home_period_test.dart (semaine, année) et home_month_picker_test.dart (octobre, retour au mois courant) — `home.remaining` absent
  - integration_test/home_carousel_test.dart — `home.carousel` / « Reste sur les comptes » absents

## Green

- Fichiers : lib/domain/dashboard/month_summary.dart, lib/application/dashboard/month_summary.dart, lib/ui/screens/dashboard/{home_screen,month_card,summary_sections,home_carousel}.dart, lib/l10n/app_{fr,en}.arb (+ généré) ; supprimé lib/application/dashboard/balance_visibility.dart
- Changement : `MonthSummary.balance` (somme des soldes du filtre, calculée dans le provider) remplace `forecast`, `forecastStatus` et `hasForecast`. Accueil : carrousel `HomeCarousel` (carte principale `home.remaining` / `home.spent`, puis `CategoriesCard`, 3 points touchables, 3ᵉ place réservée), « À venir » après « Dernières opérations ». Textes l10n de prévision, de statut et de solde masqué retirés, `remainingOnAccounts` / `remainingOnAccount` ajoutés.
- Suite : `flutter test` : 8 échecs contre 2 à la baseline (les 2 de la baseline subsistent : connect_bank ; architecture_test passe désormais). `just lint` propre ; `just e2e-file home_carousel` passe ; aucun fichier de test modifié (non indexé).
- Questions ouvertes :
  - home_balance_first_test.dart (« spent, budget… » l.65 et « À venir… » l.194) : les littéraux `'sur 2 450 € de budget'` et `'−54,20 €'` ont des espaces simples au lieu de U+202F / U+00A0 (le HEAD de home_screen_test a les bons) ; ils ne peuvent pas passer.
  - home_screen_test.dart l.55 : `find.text('2 096,77 €')` (ancien total de prévision) est incompatible avec « Prévision fin de mois » absent ; plus aucun texte ne l'affiche.
  - Tests existants qui figent l'ancien accueil, non touchés : test/ui/screens/stats/categories_test.dart (« Tout voir » sans glisser), et les tests de prévision sur l'accueil « confirming deletes… forecast on the home drops » (delete_habit_test), « disabling Black Friday lowers the home forecast » et « a folded habit… home forecast » (annual_habits ou no_double_count).
  - integration_test/operations_test.dart et scheduled_list_test.dart : à vérifier (E2E non lancés).

## Review

- Verdict : fix first
- Must fix : lib/ui/screens/dashboard/month_card.dart:56-85 — tailles hors maquette/spec : solde 36 px (spec 38, gras, letterSpacing -1,2), dépensé 24 px (spec 20, w600), libellés 13 px (maquette 12), « sur … de budget » à vérifier (11) — aligner sur `.scratch/dashboard/spec.md` l.9 et `docs/product/maquette/index.html` l.63-80
- Consider :
  - test/helpers/forecast_total.dart — les tests season/delete_habit lisent maintenant `monthForecastProvider` (mêmes littéraux 232088, 221298, 236088, 232494 ; le comportement protégé, l'invalidation en session, reste couvert) mais ne passent plus par un écran ; si une autre vue affiche la prévision du mois, la lire en UI.
  - lib/ui/screens/dashboard/summary_sections.dart:33 — CategoriesCard : padding (22,12,14,14) vs maquette (16,16,18) ; vérifier le rendu.
  - test/ui/screens/dashboard/home_balance_first_test.dart:107 — `home.balance` en `findsNothing` : assertion négative sur une clé supprimée, peu utile.
  - Mort : rien trouvé (l10n, observateur, champs `MonthSummary`, `forecast.dart` : plus de référence ; `accountsTotalProvider` sert toujours aux Comptes). `just lint` propre. `flutter test` : 2 échecs de la baseline (architecture_test : gap/ et add/ importés entre écrans, hors périmètre ; connect_bank).

## Answer

La carte principale affiche « Reste sur les comptes » ou « Reste sur le <compte> » et le solde de l'app (`MonthSummary.balance` : tous les comptes, épargne comprise, avec le filtre Tous). Sous le solde viennent le dépensé de la période, « sur <budget> de budget » et l'anneau. Tailles de la maquette : 38 / 20 / 12, anneau de 68 px.

`balance_visibility.dart` est supprimé, ainsi que le champ de prévision de `MonthSummary` et les textes l10n devenus inutiles. Le carrousel (`HomeCarousel`) est un `PageView` qui montre la carte principale puis Par catégorie (4 lignes compactes, « Tout voir »). Ses trois points sont touchables, et la 3ᵉ place est réservée à D03. « À venir ce mois » est passé en bas de la page.

Régression trouvée par l'E2E. L'accueil ne lisant plus la prévision, les habitudes annuelles se chargeaient tard sur Comptes. La section grandissait et décalait « + Ajouter un paiement programmé ». `Shell` précharge maintenant `annualHabitsProvider`.

Les tests de prévision des statistiques lisent maintenant `monthForecastProvider` (`test/helpers/forecast_total.dart`, qui fait des `pump` jusqu'à obtenir une valeur).

Vérifié : `flutter test` +1458 -2 (les deux mêmes échecs que la baseline), `just lint` propre, `just e2e-summary` +60.
