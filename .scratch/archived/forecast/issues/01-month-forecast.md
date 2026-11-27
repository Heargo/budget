# Prévision des dépenses du mois

Status: resolved
Type: task
Blocked by: M02
UI: non

Spec: `../spec.md`, ADR 0006

## À faire

- `forecastMonth({today, transactions, scheduled, accountFilter, seasonalCoefficient = 1, annualHabits = []})` → `MonthForecast { spent, variableDailyAverage, remainingDays, remainingScheduled, habitsPart, total }`.
- Provider `monthForecastProvider(accountFilter)`.

## Critères d'acceptation

- [ ] Cas construit à la main : 3 mois précédents de 92 jours avec 3 680 € de dépenses variables → moyenne 40 €/j ; au 27 nov. (3 jours restants), 1 000 € dépensés, une échéance de 54,20 € le 30 → total 1 174,20 €.
- [ ] Les virements et les échéances déjà passées ne sont pas comptés en double.
- [ ] Avec un coefficient 1,06 : 1 000 + 40 × 3 × 1,06 + 54,20 = 1 181,40 €.
- [ ] Le filtre de compte restreint transactions et échéances.

## Baseline

`just test-summary` (develop, 2e02d99) : 130 passed, 0 failed.

## Seams

- **`forecastMonth` de `lib/domain/forecast/`** (Dart pur, données construites à la main) : attrape la moyenne journalière des dépenses variables sur les 3 mois calendaires précédents, les jours restants, les échéances restantes du mois (récurrences, y compris `materializedThrough`), le coefficient saisonnier, les habitudes, le filtre de compte, l'exclusion des virements et des opérations issues d'échéances ; rate la base.
- **`monthForecastProvider(filter)`** dans un `ProviderContainer` sur la base démo, horloge 27/11/2026 : attrape le câblage dépôts → domaine (valeur littérale du total pour le filtre Compte courant, calculée à la main depuis `DemoData`) ; rate l'UI.

## Red

- Fichiers de test : `test/domain/forecast/month_forecast_test.dart`, `test/application/month_forecast_test.dart`
- Lancer : `flutter test test/domain/forecast/month_forecast_test.dart test/application/month_forecast_test.dart`
- API attendue (à créer sous `lib/`) :
  - `lib/domain/forecast/account_filter.dart` : `AccountFilter` (clé de famille : `==`/`hashCode`), `const AccountFilter.all()`, `const AccountFilter.account(String id)`.
  - `lib/domain/forecast/month_forecast.dart` : `MonthForecast { Money spent, Money variableDailyAverage, int remainingDays, Money remainingScheduled, Money habitsPart, Money total }` (montants positifs = dépenses) et `MonthForecast forecastMonth({required DateTime today, required List<Transaction> transactions, required List<ScheduledPayment> scheduled, required AccountFilter accountFilter, double seasonalCoefficient = 1, List<…> annualHabits = const []})` ; arrondi au centime. `spent` = dépenses du mois jusqu'à `today` hors virements, y compris celles issues d'échéances ; la moyenne exclut `scheduledPaymentId` et virements ; `remainingScheduled` = occurrences de dépenses (montant < 0, hors `transfer`/`income`) après `today` jusqu'à fin de mois et après `materializedThrough`.
  - `lib/application/forecast.dart` : `monthForecastProvider` = `FutureProvider.family<MonthForecast, AccountFilter>` (lit `clockProvider` et les dépôts ; test via `.future`).
  - Les tests ne couvrent pas `annualHabits` (seulement `habitsPart == Money(0)` par défaut) : son type est laissé à l'implémentation.
- En échec : 12 tests, tous en erreur de compilation (symboles manquants), les 2 fichiers :
  - domaine (9) : base (total 1 174,20 €) — `forecastMonth`/`AccountFilter` absents ; coefficient 1,06 (1 181,40 €) ; virements exclus ; échéances revenu/virement exclues ; échéance matérialisée comptée une fois ; occurrence ≤ `materializedThrough` non recomptée ; récurrence hebdo (restantes du mois) ; filtre de compte (a, b, tous) ; sans historique, moyenne 0.
  - provider (3) : `monthForecastProvider` absent ; Compte courant sur `DemoData` au 27/11 (dépensé 1 732,27 €, restant 54,20 €, total 1 786,47 €) ; Joint (310,30 €) ; tous comptes (2 096,77 €).

## Green

- Fichiers : `lib/domain/forecast/account_filter.dart`, `lib/domain/forecast/month_forecast.dart`, `lib/application/forecast.dart`
- Changement : `forecastMonth` pur (dépensées du mois hors virements ; moyenne des 3 mois calendaires précédents hors virements et `scheduledPaymentId` ; échéances restantes via `Recurrence.occurrences`, après `materializedThrough`, dépenses seulement) ; `AccountFilter` ; `AnnualHabitOccurrence { date, amount }` minimal pour `annualHabits` ; `monthForecastProvider` (FutureProvider.family) lit horloge et dépôts.
- Suite : 142 réussis, 0 échoué (baseline 130 + 12 nouveaux) ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider : une échéance ≤ today non encore matérialisée n'est comptée nulle part (hypothèse : A02 matérialise avant la prévision ; repris dans A02) ; bornes de dates non testées (opération le jour même, échéance le 1er du mois suivant, passage d'année) ; arrondi de la moyenne ; moyenne en `double`.

## Answer

- `forecastMonth` (domaine pur, ADR 0006), `AccountFilter`, `AnnualHabitOccurrence` minimal, `monthForecastProvider` (coefficient 1 et sans habitudes jusqu'à P02).
- Démo au 27/11 : Compte courant 1 786,47 €, Joint 310,30 €, Tous 2 096,77 € (sans historique : moyenne 0 jusqu'à P02).
- Vérifié : 142 tests passés (baseline 130), lint propre.
