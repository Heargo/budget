# Solde prévu sur 30 jours

Status: resolved
Type: task
Blocked by: P02, A02
UI: oui

Spec: `../spec.md`, ADR 0006

## À faire

- Domaine : `forecastBalance({account, today, days: 30, scheduled, habits, dailyVariable, coefficients, includeVariable})` → 31 points + événements (échéances, habitudes) datés.
- UI (écran Comptes, sous les cartes) : carte « Solde prévu · <compte> », courbe `fl_chart` avec zone pastel et points d'événements, axe 27 nov. → 27 déc., tuiles « Dans 30 jours » et « Point bas · <date> », interrupteur « Inclure les dépenses variables estimées (X €/jour) » ; les habitudes annuelles apparaissent dans la liste des programmés (« Habitude annuelle · vue en 2024 et 2025 »).

## Critères d'acceptation

- [x] Domaine, cas à la main : solde 1 000 €, échéance +2 000 € à J+4 et −900 € à J+5, variable 10 €/j coefficient 1 → J+30 = 1 800 € ; point bas J+3 = 970 €.
- [x] Une récurrence hebdomadaire compte chaque semaine de la fenêtre.
- [x] Interrupteur désactivé : la part variable disparaît.
- [x] Test widget : sélectionner Livret A change le titre de la carte et la liste.
- [x] E2E : Comptes → Compte joint → la carte affiche « Solde prévu · Compte joint ».

## Baseline

`just test-summary` (develop, après P02) : 232 passed, 0 failed. E2E : non exécutable sur cette machine (`ninja` absent, le build Linux échoue).

## Seams

- **Fonction pure `forecastBalance(...)`** de `lib/domain/forecast/` (`today` en paramètre) : attrape le cas à la main (J+30 = 1 800 €, point bas J+3 = 970 €), les 31 points, les événements datés (échéances, habitudes), la récurrence hebdomadaire comptée chaque semaine, la part variable retirée quand `includeVariable` est faux ; rate l'UI.
- **Écran Comptes** en test widget (`pumpApp`, démo avec historique, `Clock` fixe au 27 nov.) : attrape la carte « Solde prévu · <compte> », les tuiles « Dans 30 jours » / « Point bas · <date> », l'interrupteur des dépenses variables, le changement de titre et de liste en sélectionnant Livret A, l'habitude annuelle dans la liste des programmés ; rate le rendu exact de la courbe.
- **E2E `integration_test/balance_forecast_test.dart`** : Comptes → Compte joint → « Solde prévu · Compte joint ».

## Red

- Fichiers de test : `test/domain/forecast/balance_forecast_test.dart`, `test/ui/screens/accounts/balance_forecast_test.dart`, `integration_test/balance_forecast_test.dart`
- Lancer : `flutter test test/domain/forecast/balance_forecast_test.dart` ; `timeout 200 flutter test test/ui/screens/accounts/balance_forecast_test.dart --plain-name "<nom>"` (un test à la fois) ; E2E `xvfb-run -a flutter test integration_test/balance_forecast_test.dart -d linux` (non exécutable ici, vérifié par `flutter analyze`)
- Contrat inventé par les tests : `lib/domain/forecast/balance_forecast.dart` exporte `forecastBalance({account, balance: Money, today, scheduled, habits: List<AnnualHabitOccurrence>, dailyVariable: Money, coefficients: List<double>, includeVariable, days = 30})` → `BalanceForecast{points: [BalancePoint{date, balance}], events: [BalanceEvent{date, amount signé}]}` ; clés UI `balance.in30`, `balance.includeVariable` (Switch), `habit.<clé d'habitude>` (ex. `habit.restaurants@12`) avec texte « Habitude annuelle · vue en 2024 et 2025 ».
- En échec : 13 tests
  - domaine (8) : cas à la main J+30 = 1 800 € / J+3 = 970 €, 31 points, événements des échéances, hebdomadaire chaque semaine, autre compte ignoré, habitude annuelle datée, includeVariable faux, coefficient du mois de chaque jour — `balance_forecast.dart` et `forecastBalance` n'existent pas (erreur de compilation)
  - widget (4) : carte « Solde prévu · Compte courant » + axe + tuiles ; interrupteur variable ; Livret A change titre et liste ; habitude annuelle dans la liste — carte, tuiles, interrupteur et ligne d'habitude absents de l'écran Comptes (les deux premiers échouent sur « No element » ; les deux autres peuvent bloquer jusqu'au timeout, ce qui compte comme rouge)
  - E2E (1) : Comptes → Compte joint → « Solde prévu · Compte joint » — carte absente (non exécuté, `flutter analyze` propre)

## Green

- Fichiers : `lib/domain/forecast/balance_forecast.dart`, `lib/application/forecast.dart`, `lib/ui/screens/accounts/balance_forecast_card.dart`, `lib/ui/screens/accounts/accounts_screen.dart`, `lib/ui/screens/accounts/scheduled_section.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `forecastBalance` pur (31 points, événements échéances et habitudes, coefficient du mois de chaque jour) ; providers `includeVariableProvider` et `balanceForecastProvider(accountId)` ; carte « Solde prévu · compte » (courbe `fl_chart`, axe, tuiles « Dans 30 jours » / « Point bas », interrupteur) sous les cartes de comptes ; lignes « Habitude annuelle · vue en … » dans les programmés (clé `habit.restaurants@12`).
- Suite : 242 réussis, 2 échoués (baseline 232 ; 13 rouges dont 11 verts). Lint propre, aucun fichier de test modifié.
- Questions ouvertes : (1) les 2 échecs restants (interrupteur, habitude annuelle) viennent de `pumpApp`, qui amorce `DemoData.seed` sans historique : avec `seedDemoWithHistory` dans `test/helpers/pump_app.dart` les 4 tests widget passent, mais 6 autres tests de la suite cassent, donc le helper global n'est pas la bonne correction (option : paramètre/`database:` dans les tests, ou historique dans la démo). (2) la clé attendue `habit.restaurants@12` n'existe que si on retire les préfixes `cat:` et `cat-` de `cat:cat-restaurants@12` ; je l'ai fait dans l'UI (`_habitKey`).

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/screens/accounts/scheduled_section.dart:113 — doc comment orphelin sur `_HabitRow` (« habit key without its grouping prefix »), reste du dépouillement retiré — le supprimer ou décrire la ligne d'habitude.
  - .scratch/forecast/issues/03-balance-forecast.md (Green) — « 242 réussis, 2 échoués » et la question ouverte sur `_habitKey` sont périmés (244 passed, clé brute `habit.cat:cat-restaurants@12`) ; le Red cite aussi `habit.restaurants@12` — mettre à jour avant archivage.
  - lib/ui/screens/accounts/balance_forecast_card.dart:34 — `result!` derrière `forecast != null` : lire `forecast` via `result` pour éviter le `!`.
  - lib/application/forecast.dart:~160 — `balanceForecastProvider` recalcule habitudes et coefficients déjà calculés pour `monthForecastProvider` (duplication) ; à factoriser si un troisième consommateur apparaît.
  - test/ui/screens/accounts/balance_forecast_test.dart:36 — le test de la carte sur démo de base ne vérifie aucune valeur de tuile ; le domaine couvre les valeurs.

## Answer

- Domaine : `forecastBalance` (`lib/domain/forecast/balance_forecast.dart`, pur) → 31 points et événements datés (échéances, habitudes), coefficient du mois de chaque jour, part variable retirée si `includeVariable` est faux.
- Application : `includeVariableProvider`, `balanceForecastProvider(accountId)`.
- UI : carte « Solde prévu · <compte> » sous les cartes de l'écran Comptes (`balance_forecast_card.dart`, courbe `fl_chart`, axe 27 nov. → 27 déc., tuiles « Dans 30 jours » et « Point bas », interrupteur) ; lignes « Habitude annuelle · vue en … » dans la liste des programmés.
- Corrections de l'orchestrateur après green (les sections Red/Green ci-dessus sont antérieures) : les tests widget interrupteur et habitude utilisent une base `seedDemoWithHistory` (la démo de base n'a ni moyenne variable ni habitudes) ; clé de ligne d'habitude = `habit.<AnnualHabit.key>` brut (`habit.cat:cat-restaurants@12`), le dépouillement de préfixes du green est retiré.
- Vérifié : 244 passed (baseline 232), `just lint` propre. E2E écrit mais **non exécuté** (`ninja` absent) : critère E2E non coché.

- Mise à jour (2026-11-27, après réparation de la suite E2E) : l'E2E passe en headless (`just e2e-summary` : 11/11).
