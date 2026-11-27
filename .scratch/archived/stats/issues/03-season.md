# Statistiques : onglet Saison

Status: resolved
Type: task
Blocked by: T01
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [x] 12 barres ; novembre et décembre en noir.
- [x] Les 5 habitudes de `DemoData` sont listées avec « ~<estimation> », fenêtre, compte et historique (« 2024 : 380 € · 2025 : 455 € »).
- [x] Désactiver Black Friday baisse la prévision de l'accueil (même session).
- [x] E2E : désactiver une habitude puis la réactiver.

## Baseline

`just test-summary` (develop, après T02) : 267 passed, 0 failed. `just e2e-summary` : 12 passed (79 s).

## Seams

- **Données de l'onglet Saison** (provider de `lib/application/` dans un `ProviderContainer`, base `seedDemoWithHistory`, `Clock` fixe au 27 nov. ; logique pure dans `lib/domain/stats/` si besoin) : attrape les 12 coefficients, le mois courant et le suivant mis en avant, les 5 habitudes avec estimation, fenêtre, compte et historique par année, et la prévision de novembre qui baisse quand on désactive Black Friday ; rate l'UI.
- **Écran Statistiques, onglet Saison** en test widget (`pumpApp` avec base `seedDemoWithHistory`) : attrape les 12 barres (novembre et décembre en noir, via `Key`/`Semantics` documentés), « ~<estimation> », « 2024 : 380 € · 2025 : 455 € », l'interrupteur d'une habitude, la baisse de la prévision de l'accueil dans la même session ; rate le rendu exact.
- **E2E `integration_test/stats_season_test.dart`** : désactiver une habitude puis la réactiver.

Note : les coefficients de la démo ne valent pas ceux de la maquette (incohérence du spec, voir P02 archivé) ; les tests prennent les valeurs calculées, pas celles de la maquette.

## Red

- Fichiers de test : `test/application/season_test.dart`, `test/ui/screens/stats/season_test.dart`, `integration_test/stats_season_test.dart`
- Lancer : `flutter test test/application/season_test.dart test/ui/screens/stats/season_test.dart` ; `just e2e-file stats_season`
- Contrat posé par les tests : `seasonProvider` (`FutureProvider.family<Season, AccountFilter>` dans `lib/application/stats.dart`) ; `Season { coefficients (12 doubles), currentMonth, nextMonth, habits (List<AnnualHabitState>), forecast (Money, prévision du mois courant) }`. Onglet « Saison » (3e onglet du toggle). Barre du mois m : `Key('stats.season.bar.<m>')`, nœud `Semantics` `selected` quand elle est noire (mois courant et suivant). Ligne d'habitude : `Key('stats.season.habit.<habit.key>')` (ex. `cat:cat-misc@11`), son `Switch` : `Key('stats.season.habit.<habit.key>.switch')`. Textes attendus (espaces insécables ignorés) : `~120 €`, `2024 : 115 € · 2025 : 125 €`, nom court du compte (Courant/Joint). Prévision accueil : 2 321,41 € puis 2 201,41 € sans Black Friday.
- En échec : 8 tests
  - 12 coefficients de la démo — `seasonProvider`/`Season` n'existent pas (erreur de compilation)
  - mois courant et suivant mis en avant — idem
  - 5 habitudes avec estimation, fenêtre, compte, historique — idem
  - prévision de novembre −120 € sans Black Friday — idem
  - 12 barres, novembre et décembre en noir — onglet « Saison » absent
  - 5 habitudes listées avec « ~<estimation> » et historique — onglet « Saison » absent
  - désactiver Black Friday baisse la prévision de l'accueil — onglet « Saison » absent (la précondition 2 321,41 € passe)
  - E2E désactiver puis réactiver une habitude — onglet « Saison » absent

## Green

- Fichiers : `lib/application/stats.dart`, `lib/application/forecast.dart`, `lib/application/navigation.dart`, `lib/domain/annual_habit_repository.dart`, `lib/data/repositories/drift_annual_habit_repository.dart`, `lib/ui/screens/stats/season_tab.dart`, `lib/ui/screens/stats/stats_screen.dart`, `lib/ui/screens/dashboard/home_screen.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : `seasonProvider`/`Season` (coefficients sur tout l'historique, habitudes triées à partir du mois courant, prévision recalculée à frais via `computeMonthForecast`/`computeAnnualHabits` extraits des providers) ; onglet « Saison » (12 barres `Semantics selected`, lignes d'habitudes avec interrupteur). `_disabledHabits` lit désormais l'état stocké (`AnnualHabitRepository.disabled()`) pour ne jamais être en retard sur une écriture. `statsTabProvider` devient `enum StatsTab { evolution, categories, season }` (pas de `trend` : pas d'onglet correspondant à ce stade).
- Suite : 274 réussis / 0 échoué (baseline 267) ; `just e2e-file stats_season` passe.
- Questions ouvertes : `just lint` signale 1 info dans `test/ui/screens/stats/season_test.dart:65` (`SemanticsFlag.hasFlag` déprécié), fichier de test que je ne dois pas modifier ; à corriger côté red.

## Review

Verdict : ship. Must fix : aucun. `enum StatsTab` et `AnnualHabitRepository.disabled()` (lecture directe pour une prévision fraîche après écriture) jugés justifiés. Consider reportés dans `.scratch/FOLLOWUPS.md`.

## Answer

- Application : `seasonProvider` / `Season` (12 coefficients, mois courant et suivant, habitudes avec état, prévision du mois) ; `computeMonthForecast` et `computeAnnualHabits` extraits des providers existants ; `AnnualHabitRepository.disabled()`.
- UI : onglet Saison (12 barres, novembre et décembre en noir avec `Semantics selected`, lignes d'habitudes avec « ~<estimation> », fenêtre, compte, historique par année et interrupteur). `statsTabProvider` devient `enum StatsTab`.
- Orchestrateur : test widget migré de `hasFlag(SemanticsFlag.isSelected)` (déprécié) vers `flagsCollection.isSelected == Tristate.isTrue`.
- Valeurs issues de `seedDemoWithHistory` (pas de la maquette) : Black Friday ~120 € (2024 : 115 € · 2025 : 125 €) ; prévision de l'accueil 2 321,41 € → 2 201,41 € sans Black Friday.
- Vérifié : 274 passed (baseline 267), `just lint` propre, `just e2e-summary` 13/13 en 87 s.
