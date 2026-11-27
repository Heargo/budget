# Saisonnalité et habitudes annuelles

Status: resolved
Type: task
Blocked by: P01
UI: non

Spec: `../spec.md`, ADR 0006

## À faire

- `seasonalCoefficients(history)` → 12 coefficients ; 1 pour un mois sans historique.
- `detectAnnualHabits(history, today)` → `AnnualHabit { key, label, categoryId, window (mois, jour début, jour fin), estimate, occurrences par année }` : même catégorie (ou libellé normalisé proche) dans une fenêtre de ±15 jours, au moins 2 années, hors paiements programmés.
- Historique de démo (spec) ; table `annual_habits`.
- `monthForecastProvider` utilise le coefficient du mois et les habitudes activées du reste du mois.

## Critères d'acceptation

- [x] Historique synthétique : novembre à 1 060 € et mois moyen 1 000 € deux années de suite → coefficient de novembre 1,06.
- [x] Une dépense « Cadeaux » de 380 € le 15/12/2024 et 455 € le 18/12/2025 → une habitude, estimation 417,50 €, fenêtre en décembre.
- [x] Une seule année → pas d'habitude.
- [x] Avec `DemoData` : les 5 habitudes du spec sont détectées ; la prévision de novembre (Tous) inclut Black Friday ; la désactiver retire ~120 € de la prévision.

## Baseline

`just test-summary` (develop, après S04) : 221 passed, 0 failed.

## Seams

- **Fonctions pures `seasonalCoefficients(history)` et `detectAnnualHabits(history, today)`** de `lib/domain/forecast/` (historiques synthétiques, `today` en paramètre) : attrape le coefficient 1,06 de novembre, 1 pour un mois sans historique, l'habitude « Cadeaux » 417,50 € en décembre, pas d'habitude sur une seule année, l'exclusion des paiements programmés ; rate la base et le provider.
- **`monthForecastProvider` (et l'activation d'une habitude, table `annual_habits`)** dans un `ProviderContainer` (base Drift en mémoire avec `DemoData` complété de l'historique 2 ans, `Clock` fixe en novembre) : attrape les 5 habitudes du spec détectées sur la démo, Black Friday dans la prévision de novembre (Tous), et ~120 € retirés quand on la désactive ; rate l'UI (aucune ici).

## Red

- Fichiers de test : `test/domain/forecast/seasonality_test.dart`, `test/application/annual_habits_test.dart`
- Lancer : `flutter test test/domain/forecast/seasonality_test.dart test/application/annual_habits_test.dart`
- En échec : 9 tests initiaux (puis 2 ajoutés après review, voir en bas), tous par symbole manquant (erreur de compilation) :
  - seasonalCoefficients : novembre à 1 060 € → 1,06 — `lib/domain/forecast/seasonality.dart` absent
  - seasonalCoefficients : sans historique → 1 pour les 12 mois — idem
  - detectAnnualHabits : Cadeaux 2024/2025 → une habitude à 417,50 € en décembre — `lib/domain/forecast/annual_habits.dart` absent
  - detectAnnualHabits : une seule année → aucune habitude — idem
  - detectAnnualHabits : occurrences à plus de 15 jours → aucune habitude — idem
  - detectAnnualHabits : paiements programmés exclus — idem
  - application : 5 habitudes de la démo, Black Friday dans la prévision de novembre, désactivation retire ~120 € (3 tests) — `lib/data/demo/history.dart` (`seedDemoWithHistory(db)`), `annualHabitsProvider` (liste de `{habit, enabled}`), `annualHabitRepositoryProvider.setEnabled(key, enabled:)` absents
- API supposée par les tests : `seasonalCoefficients(List<Transaction>) -> List<double>` (index 0 = janvier) ; `detectAnnualHabits(history, today) -> List<AnnualHabit{key,label,categoryId,window{month,startDay,endDay},estimate: Money,occurrences: Map<int,Money>}>` ; `seedDemoWithHistory` = `DemoData.seed` + historique 2 ans (séparé pour ne pas casser les tests existants dont la moyenne journalière démo est 0). Libellés démo attendus : Black Friday, Anniversaire, Cadeaux de Noël, Soldes d'hiver, Vacances d'hiver (apostrophe droite).

## Green

- Fichiers : `lib/domain/forecast/seasonality.dart`, `lib/domain/forecast/annual_habits.dart`, `lib/domain/annual_habit_repository.dart`, `lib/data/repositories/drift_annual_habit_repository.dart`, `lib/data/demo/history.dart`, `lib/data/db/database.dart` (+ `.g.dart`), `lib/application/forecast.dart`, `lib/application/providers.dart`, `drift_schemas/drift_schema_v4.json`, `test/data/generated_migrations/` (régénéré par `just gen`).
- Changement : `seasonalCoefficients` et `detectAnnualHabits` (clusters de ±15 jours par catégorie, ≥ 2 années, hors programmés) en domaine pur, plus `upcomingHabitOccurrences` (habitudes à venir du mois, déjà dépensées exclues). Table `annual_habits` (schemaVersion 4, migration, schema dump), dépôt Drift, `annualHabitsProvider`, `disabledHabitsProvider` et `annualHabitRepositoryProvider`. `monthForecastProvider` applique le coefficient du mois (historique avant le mois courant) et les habitudes activées. `seedDemoWithHistory` génère 2024-01 à 2026-10 avec les 5 habitudes.
- Suite : 230 réussis, 0 échoué (baseline 221 + 9 nouveaux) ; lint propre.
- Questions ouvertes : `test/data/generated_migrations/schema.dart` (fichier généré, suivi par git) est modifié par `just gen`, inévitable avec le bump ; les coefficients de la démo sont relatifs à leur moyenne (1,097), donc ne valent pas exactement ceux de la maquette.
- Ajoutés après review :
  - `seasonality_test.dart` « averages per-year ratios, a partial year included » (attendu 1,25) — rouge avec l'implémentation actuelle (formule poolée, donne ~0,70) ; la moyenne des ratios par année de l'ADR 0006 est attendue (moyenne mensuelle d'une année partielle = sur les mois présents).
  - `annual_habits_test.dart` « the forecast applies the seasonal coefficient of the month » (historique synthétique 2024/2025 + août-oct 2026, total attendu 12 720 = 4 000 × 3 × 1,06) — rouge avec l'implémentation actuelle : 12 484 (coefficient ~1,04, car la formule poolée est tirée par les mois 2026). Il rougit aussi si on retire le coefficient (12 000).
- `closeTo(12000, 2000)` de Black Friday laissé en tolérance : le générateur de démo n'existe pas encore et le spec dit « ~120 € » ; à resserrer quand il existe.

## Review

Premier passage : fix first. Retenus : formule du coefficient non conforme à l'ADR 0006 (moyenne poolée au lieu d'une moyenne des ratios par année) ; aucun test ne prouvait que la prévision applique le coefficient. Rejeté : « la démo doit reproduire les coefficients de la maquette » (voir Answer). Second passage : ship. Consider restant : pas de test unitaire dédié au cas `categoryId == null` de `upcomingHabitOccurrences` ; les clusters d'habitudes ne traversent pas le 31 déc. / 1er janv.

## Answer

- Domaine pur (`lib/domain/forecast/`) : `seasonalCoefficients` (ratio par année au mois moyen de l'année, moyenné ; 1 sans historique), `detectAnnualHabits` (même catégorie ou libellé normalisé, fenêtre ±15 jours, ≥ 2 années, hors paiements programmés), `upcomingHabitOccurrences`.
- Table `annual_habits` (schemaVersion 4, migration, dump `drift_schemas/drift_schema_v4.json`), dépôt Drift, `annualHabitsProvider` et activation par habitude (activées par défaut). `monthForecastProvider` applique le coefficient du mois à la part variable et ajoute les habitudes activées du reste du mois.
- Démo : `seedDemoWithHistory` (`lib/data/demo/history.dart`, graine fixe, 2024-01 à 2026-10) avec les 5 habitudes du spec ; séparé de `DemoData.seed` pour ne pas changer les tests existants.
- **Incohérence du spec** : les coefficients de la maquette (janv. 1,12 … déc. 1,34) ont une moyenne de 1,097, alors qu'un coefficient « mois / mois moyen de l'année » (ADR 0006) a une moyenne de 1 sur années complètes. Ils ne sont pas reproductibles tels quels : la démo les donne à un facteur 1/1,097 près (nov. ≈ 0,97, déc. ≈ 1,22). À trancher : ajuster la maquette, ou accepter ces valeurs. Le critère synthétique (nov. 1,06) passe.
- Vérifié : 232 passed (baseline 221), `just lint` propre. Black Friday désactivée retire exactement 120,00 € de la prévision de novembre (démo).
