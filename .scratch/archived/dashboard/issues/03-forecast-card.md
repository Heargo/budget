# Accueil : carte Solde prévu dans le carrousel

Status: resolved
Type: task
Blocked by: D02
UI: oui

Spec : `../spec-balance-first.md` (Solde prévu). Maquette : accueil, glisser deux fois.

## À faire

- 3ᵉ carte du carrousel : la courbe de 30 jours de `BalanceForecastCard` (Comptes) en version compacte (courbe moins haute, sans légende ni interrupteur), touchable, tuiles « Dans 30 jours » et « Point bas · <date> », lien « 30 jours · détail » vers l'écran Comptes. Mutualiser la courbe avec la carte des Comptes plutôt que la copier.
- Elle suit le filtre de l'accueil. Filtre Tous : **somme des prévisions de tous les comptes**, jour par jour, avec les échéances de tous les comptes ; à ajouter côté `lib/application/forecast.dart` (prévision d'un ensemble de comptes) et testé sans UI. Un virement entre deux comptes du filtre s'annule dans la somme.
- `includeVariableProvider` (interrupteur des Comptes) s'applique à cette carte.
- La carte des Comptes ne change pas.

## Critères d'acceptation

- [x] Filtre Compte courant : même point bas et même « Dans 30 jours » que la carte Solde prévu · Compte courant de l'écran Comptes.
- [x] Filtre Tous : « Dans 30 jours » = somme des « Dans 30 jours » des trois comptes ; un virement Courant → Livret A ne change pas la courbe.
- [x] Toucher la courbe le 30 nov. ⇒ le solde du jour et « Assurance auto −54,20 € ».
- [x] « 30 jours · détail » ouvre Comptes.
- [x] Interrupteur des dépenses variables coupé dans Comptes ⇒ la carte de l'accueil change aussi.

## Baseline

`flutter test` : +1458 -2, mesuré sur `6a2ca76`, juste après D02, sans relancer (le code n'a pas changé depuis). Les deux échecs sont déjà présents et hors périmètre : `test/architecture_test.dart` et `test/ui/screens/settings/connect_bank_test.dart` (« home alerts 7 days before the end of the access »). E2E : +60.

## Seams

1. **Provider de prévision d'un ensemble de comptes (`lib/application/forecast.dart`) dans un `ProviderContainer`** (Drift en mémoire, `DemoData`, `Clock` fixe au 27/11/2026). Ce qu'il attrape :
   - Tous : la somme jour par jour des prévisions des comptes et les échéances de tous les comptes ;
   - un virement entre deux comptes du filtre s'annule ;
   - `includeVariableProvider` est appliqué ;
   - un compte seul donne la même chose que la prévision du compte.
   Rate le rendu.
2. **Accueil en test widget** (`pumpApp`, `DemoData`) : glisser deux fois (ou `home.carousel.dot.2`) montre la carte Solde prévu, avec « Dans 30 jours » et « Point bas · <date> » égaux à ceux de la carte des Comptes pour Compte courant. Toucher la courbe le 30 nov. affiche le solde et « Assurance auto −54,20 € ». « 30 jours · détail » ouvre Comptes. Couper l'interrupteur dans Comptes change la carte de l'accueil. La carte des Comptes reste inchangée. Rate la navigation réelle.
3. **E2E `integration_test/`** : glisser jusqu'à Solde prévu, puis « 30 jours · détail » mène à Comptes. Rate les détails de rendu.

## Red

- Fichiers de test : `test/application/filter_forecast_test.dart`, `test/ui/screens/dashboard/home_forecast_card_test.dart`, `integration_test/home_forecast_card_test.dart`
- Lancer : `timeout 120 flutter test test/application/filter_forecast_test.dart test/ui/screens/dashboard/home_forecast_card_test.dart` puis `just e2e-file home_forecast_card`
- Symboles et clés attendus (à créer au green) : `filterBalanceForecastProvider(AccountFilter)` dans `lib/application/forecast.dart` (`FutureProvider.autoDispose.family<AccountBalanceForecast, AccountFilter>`, somme jour par jour pour Tous) ; clés `home.forecast.in30` et `home.forecast.low` (même structure de textes que `balance.in30` / `balance.low`) ; texte « 30 jours · détail » ; l'infobulle de la courbe compacte contient `Assurance auto −54,20 €` (libellé et montant dans un seul Text) et la date `30 nov.` dans un Text séparé ; la courbe est un `LineChart` ; troisième point `home.carousel.dot.2`.
- En échec : 7 tests widget + 1 E2E + 1 fichier non compilable (6 tests du seam 1)
  - `filter_forecast_test.dart` (6 tests) — `filterBalanceForecastProvider` n'existe pas (erreur de compilation)
  - 3ᵉ point : carte avec tuiles et lien — pas de carte Solde prévu, `home.forecast.in30` absent
  - glisser deux fois — pas de « 30 jours · détail »
  - Compte courant : mêmes chiffres que Comptes — tuiles de l'accueil absentes
  - Tous : somme des trois comptes — tuile de l'accueil absente
  - toucher la courbe le 30 nov. — pas de `LineChart` sur la 3ᵉ page
  - « 30 jours · détail » ouvre Comptes — lien absent
  - interrupteur des Comptes : la carte de l'accueil — carte absente
  - E2E `home_forecast_card_test.dart` — pas de « Dans 30 jours » après deux glissements

## Green

- Fichiers : `lib/application/forecast.dart`, `lib/ui/widgets/balance_curve.dart` (nouveau), `lib/ui/widgets/forecast_tile.dart` (nouveau), `lib/ui/screens/dashboard/forecast_card.dart` (nouveau), `lib/ui/screens/dashboard/home_screen.dart`, `lib/ui/screens/accounts/balance_forecast_card.dart`, `lib/l10n/app_{fr,en}.arb` (`homeForecastDetail`)
- Changement : `filterBalanceForecastProvider` renvoie la prévision du compte, ou pour Tous la somme jour par jour des prévisions de chaque compte (échéances concaténées, `includeVariableProvider` appliqué via `balanceForecastProvider`). La courbe et les tuiles de `BalanceForecastCard` sont extraites en `BalanceCurve` / `ForecastTile`, partagées ; `compact: true` ajoute le montant au libellé de l'infobulle. `HomeForecastCard` est la 3ᵉ page du carrousel, son lien bascule sur l'onglet Comptes.
- Suite : `flutter test` +1471 -2 (baseline +1458 -2, +13 nouveaux tests, mêmes 2 échecs hors périmètre : `architecture_test.dart`, `connect_bank_test.dart`). `just lint` propre. E2E `home_forecast_card`, `accounts`, `balance_forecast`, `balance_legend` : verts. Aucun fichier de test modifié, aucun symbole réexporté.
- Questions ouvertes : pour Tous, un virement entre comptes apparaît deux fois dans `events` (−x et +x) ; les points s'annulent bien, seul le survol de la courbe le montre.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - `lib/application/forecast.dart:~330` — `parts.first` lève `StateError` si aucun compte ; renvoyer une prévision vide ou laisser la carte vide.
  - `lib/application/forecast.dart:~351` — pour Tous, le virement entre comptes reste en double dans `events` (−x, +x) : points corrects, mais l'infobulle et les pastilles de la courbe montrent deux lignes « Virement ». Le ticket ne demande que l'annulation dans la somme, donc à traiter dans un ticket à part (ex. fusionner par `transferId`/date), pas ici.
  - `lib/ui/screens/dashboard/forecast_card.dart:~75` — `_low` dupliqué avec `BalanceForecastCard._low` ; à remonter sur `BalanceForecast`.

## Answer

`filterBalanceForecastProvider(AccountFilter)` (`lib/application/forecast.dart`) donne la prévision d'un compte. Pour Tous, il fait la somme jour par jour des prévisions de chaque compte, avec les échéances de tous les comptes, et `includeVariableProvider` s'applique via `balanceForecastProvider`. Un virement entre deux comptes s'annule donc dans les points.

La courbe et les tuiles de `BalanceForecastCard` sont extraites dans `BalanceCurve` et `ForecastTile` (`lib/ui/widgets/`), partagées avec la nouvelle `HomeForecastCard`. La carte des Comptes est inchangée : `compact` vaut false par défaut. La carte compacte est la 3ᵉ page du carrousel. Son infobulle donne « date · solde · échéance », et « 30 jours · détail » bascule sur l'onglet Comptes.

Le spec de la feature est archivé sous `spec-balance-first.md`, parce que `archived/dashboard/spec.md` est déjà le spec de D01.

Vérifié : `flutter test` +1471 -2 (les deux mêmes échecs que la baseline), `just lint` propre, `just e2e-summary` +61, la review dit ship.
