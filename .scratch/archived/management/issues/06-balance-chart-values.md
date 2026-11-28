# Solde prévu : chiffres sur la courbe

Status: resolved
Type: task
Blocked by: G05
UI: oui

Spec: `../spec.md` (Chiffres sur les graphiques)

## À faire

- `balance_forecast_card.dart` (`_Curve`) : axe gauche avec le bas et le haut de la courbe arrondis (`niceTicks` de G05), et 0 en couleur négative s'il est dans l'intervalle ; abscisse « auj. », J+10, J+20, J+30 en dates courtes.
- Point bas marqué d'un point et étiqueté de son montant (`Key('balance.lowLabel')`), en couleur négative s'il est sous 0.
- Toucher la courbe : infobulle date + solde (`Key('balance.tooltip')`), et le libellé de l'échéance du jour s'il y en a une (paiement programmé, virement, habitude).
- Les étiquettes utilisent `formatRounded` (G05) ; les tuiles « Dans 30 jours » et « Point bas » gardent les centimes.

## Critères d'acceptation

- [ ] Compte courant de la démo : l'axe montre le bas et le haut de la courbe, arrondis.
- [ ] Le point bas est étiqueté de son montant arrondi, cohérent avec la tuile « Point bas ».
- [ ] Toucher le jour du loyer montre la date, le solde et « Loyer ».
- [ ] Un compte dont le solde prévu passe sous 0 affiche la graduation 0 et un point bas en couleur négative.
- [ ] Basculer « dépenses variables incluses » recalcule l'axe et le point bas.

## Baseline

`just test-summary` : 718 tests, All tests passed!

## Seams

- **Carte `BalanceForecastCard` en test widget** (`pumpApp`, `DemoData`, horloge au 27/11, compte courant) par les `Key` du ticket (`balance.lowLabel`, `balance.tooltip`) et les textes des axes : attrape les bornes arrondies (`niceTicks`), le 0 en couleur négative s'il est dans l'intervalle, les dates d'abscisse, l'étiquette du point bas cohérente avec la tuile « Point bas », l'infobulle date + solde + libellé de l'échéance, les tuiles qui gardent les centimes ; rate le rendu au pixel.
- **E2E `integration_test/`** si le ticket en demande un : lire l'étiquette du point bas sur Comptes.

## Red

- Fichiers de test : `test/ui/screens/accounts/balance_chart_values_test.dart` (nouveau), `test/ui/screens/accounts/balance_forecast_test.dart` (1er test : l'abscisse « 27 nov. » devient « auj. »)
- Lancer : `flutter test test/ui/screens/accounts/balance_chart_values_test.dart test/ui/screens/accounts/balance_forecast_test.dart`
- En échec : 7 tests (6 nouveaux + 1 modifié)
  - axe : haut arrondi « 4 344 € » (donnée démo, sans historique), abscisse « auj. », 7 déc., 17 déc., 27 déc., pas de « 0 € » — aucun libellé d'axe n'existe
  - point bas : `balance.lowLabel` « 2 094 € » (tuile « Point bas » garde « 2 094,42 € », « Dans 30 jours » « 3 022,95 € ») — clé absente
  - toucher le loyer (2 déc.) : `balance.tooltip` doit contenir « 2 déc. », « 3 454,42 € » et « Loyer » (test de glissé du doigt sur la courbe) — pas d'infobulle
  - toucher un jour sans échéance (9 déc.) : date et « 3 076,42 € », sans « Loyer » — pas d'infobulle
  - solde sous 0 (dépense passée de 2 500 € ajoutée) : graduation « 0 € » en `palette.negative`, haut « 1 844 € », `lowLabel` « −406 € » en couleur négative — absents
  - bascule des dépenses variables (base avec historique) : `lowLabel` « −34 318 € » puis « −33 806 € », haut « −31 691 € » puis « −31 556 € » — clé absente
  - `balance_forecast_test.dart` « the current account shows the card… » : attend « auj. » à la place de « 27 nov. » — texte absent
- Hypothèse d'implémentation : l'axe gauche affiche bas et haut de la courbe arrondis à l'euro (`formatRounded`), pas des multiples de `niceTicks`.

## Green

- Fichiers : `lib/ui/screens/accounts/balance_forecast_card.dart`, `lib/domain/forecast/balance_forecast.dart`, `lib/domain/forecast/month_forecast.dart`, `lib/domain/forecast/annual_habits.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : `_Curve` devient un widget à état : axe gauche (bas, haut, 0 en couleur négative si dans l'intervalle) en `formatRounded`, abscisse « auj. »/J+10/J+20/J+30, point bas marqué et étiqueté (`balance.lowLabel`), infobulle widget (`balance.tooltip`) pilotée par `touchCallback`. `BalanceEvent` et `AnnualHabitOccurrence` gagnent un `label` optionnel (défaut vide) pour le libellé de l'échéance ; clé `balanceAxisToday`.
- Suite : 724 réussis / 0 échoué (baseline 718, +6 nouveaux) ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : aucune (l'axe n'utilise pas `niceTicks`, conformément à l'hypothèse du ticket).

## Answer

- `balance_forecast_card.dart` : axe gauche avec le bas et le haut de la courbe arrondis (`formatRounded`), 0 en couleur négative s'il est dans l'intervalle ; abscisse « auj. », J+10, J+20, J+30.
- Point bas marqué et étiqueté (`balance.lowLabel`), en couleur négative sous 0 ; les tuiles gardent les centimes.
- Toucher la courbe : infobulle `balance.tooltip` (date, solde, libellé de l'échéance du jour). `BalanceEvent` et `AnnualHabitOccurrence` portent un `label`.
- Décision : l'axe affiche les bornes réelles arrondies à l'euro, pas des multiples de `niceTicks` ; c'est ce que demandent les critères (« le bas et le haut de la courbe, arrondis »).
- Vérifié : 724 tests verts (baseline 718), `just lint` propre. Pas d'E2E propre au ticket.
