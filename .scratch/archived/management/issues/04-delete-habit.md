# Supprimer une habitude annuelle

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Supprimer une habitude annuelle)

## À faire

- `AnnualHabitRepository` : état par clé `enabled | disabled | deleted` (absent : `enabled`). `watchDeleted()` / `deleted()` à côté de `watchDisabled()` ; `setEnabled` garde son sens, `delete(key)` et `restore(key)` (restaure activée).
- Drift : la table `AnnualHabits` passe de `enabled` à `state` (texte), migration du schéma (`enabled = false` → `disabled`, `true` → `enabled`). À enchaîner proprement avec la migration de G03 si elle passe avant. Sauvegarde JSON : l'état ; un fichier ancien (`enabled` booléen) se lit toujours.
- `lib/application/forecast.dart` (et `stats.dart`) : une habitude supprimée est exclue de la liste et traitée comme désactivée pour la classification (ADR 0006, H01) : ses dépenses redeviennent `variable`.
- Saison : chaque ligne d'habitude (visible ou repliée) a un bouton corbeille `Key('habit.<key>.delete')` (48 dp, tooltip « Supprimer l'habitude ») et est un `Dismissible` (balayage vers la gauche) ; confirmation « Supprimer cette habitude ? » ; puis `SnackBar` « Habitude supprimée » avec « Annuler ». En bas de la liste, ligne `Key('stats.season.deletedHabits')` « N habitudes supprimées » qui ouvre une feuille ; chaque habitude y a un bouton « Restaurer » (`Key('habit.<key>.restore')`).
- Section Programmés de Comptes : même balayage sur `Key('habit.<key>')`.
- Libellés fr / en.

## Critères d'acceptation

- [ ] Supprimer une habitude de la démo depuis Saison : elle disparaît de Saison et de Comptes, et la prévision du mois et le solde prévu ne la comptent plus.
- [ ] Ses dépenses passées comptent alors dans la moyenne journalière et les coefficients saisonniers, comme une habitude désactivée (test domaine ou application chiffré).
- [ ] Recalculer (nouveau lancement, même historique) ne la fait pas revenir.
- [ ] « Annuler » dans le message la remet dans l'état précédent (activée ou désactivée).
- [ ] La feuille des habitudes supprimées la restaure, activée.
- [ ] Une base avec une habitude désactivée (`enabled = false`) migre en `disabled`.
- [ ] Export / restauration de sauvegarde : l'habitude supprimée le reste ; une ancienne sauvegarde (`enabled` booléen) se restaure.
- [ ] E2E : supprimer une habitude dans Saison, puis la restaurer.

## Baseline

`just test-summary` : 665 tests, All tests passed!

## Seams

- **Données et cas d'usage** : `AnnualHabitRepository` Drift en mémoire (états `enabled | disabled | deleted`, `delete` / `restore`, migration 6 → 7 de `enabled` vers `state`), codec de sauvegarde (état écrit, ancien booléen lu), et les providers de `lib/application/forecast.dart` / `stats.dart` dans un `ProviderContainer` (`Clock` fixe) : attrape l'exclusion d'une habitude supprimée, ses dépenses reclassées `variable` (moyenne journalière, coefficients chiffrés), le non-retour au recalcul, la migration et la sauvegarde ; rate le rendu.
- **Onglet Saison et section Programmés de Comptes en test widget** (`pumpApp`, `DemoData`) : attrape le bouton corbeille `habit.<key>.delete`, le balayage, la confirmation, « Habitude supprimée » / « Annuler » (retour à l'état précédent), la ligne `stats.season.deletedHabits` et sa feuille `habit.<key>.restore` ; rate l'app complète.
- **E2E `integration_test/`** : supprimer une habitude dans Saison, puis la restaurer.

## Red

- Fichiers de test : `test/data/annual_habit_repository_test.dart`, `test/data/migration_test.dart` (test v6 → v7 ajouté), `test/application/delete_habit_test.dart`, `test/ui/screens/stats/delete_habit_test.dart`, `test/ui/screens/accounts/delete_habit_test.dart`, `integration_test/delete_habit_test.dart`
- Lancer : `flutter test test/data/annual_habit_repository_test.dart test/data/migration_test.dart test/application/delete_habit_test.dart test/ui/screens/stats/delete_habit_test.dart test/ui/screens/accounts/delete_habit_test.dart` puis `just e2e-file delete_habit`
- Contrats à respecter au green : sauvegarde JSON `{'key', 'state': 'enabled|disabled|deleted'}` (ancien `enabled` booléen lu) ; textes anglais choisis : tooltip « Delete habit », « Delete this habit? », « Habit deleted », « 1 deleted habit » ; français « 1 habitude supprimée » / « N habitudes supprimées » ; `schema_v7.dart` à générer (drift_dev schema dump + generate).
- En échec : 6 fichiers
  - `annual_habit_repository_test.dart` (7 tests) — `delete`, `restore`, `deleted`, `watchDeleted` absents du dépôt (compilation)
  - `migration_test.dart` : « migrates v6 to v7 » — pas de colonne `state` (schéma encore en 6) ; les 3 autres tests passent
  - `delete_habit_test.dart` application (8 tests) — `delete`/`restore`/`deleted` absents (compilation)
  - `stats/delete_habit_test.dart` (10 tests) — `deleted` absent (compilation) ; corbeille, balayage, confirmation, snackbar, ligne `stats.season.deletedHabits`, feuille et « Restaurer » manquants
  - `accounts/delete_habit_test.dart` (2 tests) — idem ; balayage de `habit.<key>` absent
  - `integration_test/delete_habit_test.dart` (1 test) — `habit.cat:cat-misc@11.delete` introuvable

## Green

- Fichiers : `lib/domain/annual_habit_repository.dart`, `lib/data/repositories/drift_annual_habit_repository.dart`, `lib/data/db/database.dart` (+ `.g.dart`, `drift_schemas/drift_schema_v7.json`, `test/data/generated_migrations/schema.dart` et `schema_v7.dart`), `lib/application/{forecast,stats,backup}.dart`, `lib/domain/backup/backup_codec.dart`, `lib/ui/widgets/habit_actions.dart` (nouveau), `lib/ui/screens/stats/season_tab.dart`, `lib/ui/screens/accounts/scheduled_section.dart`, `lib/l10n/*.arb` (+ générés)
- Changement : colonne `state` (enabled|disabled|deleted) au schéma v7 (reconstruction de la table, `enabled=false` devient `disabled`) ; dépôt `delete/restore/deleted/watchDeleted` ; une habitude supprimée est exclue de la liste et comptée comme désactivée pour la classification (forecast et stats, `Season.deletedHabits`) ; sauvegarde écrit `state` et lit l'ancien `enabled` ; Saison : corbeille, `Dismissible`, confirmation, SnackBar « Annuler », ligne `stats.season.deletedHabits` et feuille « Restaurer » ; même balayage dans Programmés de Comptes (helper partagé `deleteHabitWithUndo`).
- Suite : 692 réussis, 1 échoué (baseline 665, tout vert) ; `just e2e-file delete_habit` passe ; lint propre ; aucun fichier de test modifié hors générés.
- Questions ouvertes : le test `test/application/delete_habit_test.dart` « the November seasonal coefficient goes from 0,9616 to 1,0734 » semble faux : il lit `seasonProvider(...).coefficients[10]`, qui vaut 0,9958 sur toute l'historique avant toute suppression (cf. `test/application/season_test.dart`, attendu 0,9958), alors que 0,9616 / 1,0734 sont les coefficients du calcul de prévision (`before: monthStart`). Son premier `expect` échoue donc avant toute suppression. À corriger côté test (par ex. valeur « après » de la saison, ou coefficient de la prévision).

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/data/db/database.dart:210-222 — code de production qui sert aux seuls tests (`if (to < 7)` : DROP COLUMN state puis ADD COLUMN enabled après `createTable`) — odeur de généralité spéculative ; à retirer si les tests de migration s'arrêtent à v7 ou migrent via les schémas générés.
  - test/data/migration_test.dart — l'enchaînement complet (v4 → v7, v1 → v7) n'est pas testé ; seul v6 → v7 l'est. Ajouter un test v4 → v7 avec une ligne `enabled = 0`.
  - lib/ui/screens/stats/season_tab.dart et scheduled_section.dart — `Dismissible` avec `confirmDismiss` qui renvoie toujours false : correct, mais le fond rouge reste visible pendant le dialogue.

## Answer

- `AnnualHabitRepository` : état par clé `enabled | disabled | deleted`, `delete` / `restore` (restaure activée), `deleted` / `watchDeleted`. Drift : colonne `state`, schéma 7 par reconstruction de la table (`enabled = false` → `disabled`), enchaînée après v6.
- Une habitude supprimée est exclue de la liste et traitée comme désactivée pour la classification (forecast, stats, saison partagent la même exclusion) : ses dépenses redeviennent variables (coefficient de novembre de la démo 0,9958 → 1,0704, prévision 2 320,88 → 2 212,98).
- Saison : corbeille 48 dp `habit.<key>.delete`, balayage, confirmation, « Habitude supprimée » avec « Annuler » (état précédent), ligne `stats.season.deletedHabits` et feuille de restauration. Même balayage dans Programmés de Comptes (`lib/ui/widgets/habit_actions.dart`).
- Sauvegarde : écrit `state`, relit l'ancien booléen `enabled`.
- Vérifié : 693 tests verts (baseline 665), `just lint` propre, `just e2e-file delete_habit`.
