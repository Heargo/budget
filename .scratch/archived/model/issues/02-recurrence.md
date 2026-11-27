# Récurrences et paiements programmés (domaine + base)

Status: resolved
Type: task
Blocked by: M01
UI: non

Spec: `../spec.md`, `docs/adr/0006-previsions-deterministes.md`

## À faire

- `lib/domain/recurrence/recurrence.dart` : `Recurrence { start, interval: Interval(n ≥ 1, unit: day|week|month), end: RecurrenceEnd.never | until(date) | count(n ≥ 1) }`, `occurrences({from, to})`, `occurrence(k)`, `last` (null si sans fin).
- Mois : on garde le jour d'origine, borné à la fin du mois (31 janv. → 28 févr. → 31 mars).
- Raccourcis `RecurrencePreset` : once, weekly, biweekly, monthly, quarterly, semiannual, yearly, custom(n, unit) → `Recurrence`.
- `ScheduledPayment { id, accountId, amount, categoryId?, label, kind (bill|income|transfer|subscription), recurrence, toAccountId? }` + table + dépôt.
- `lib/domain/recurrence/describe.dart` : description structurée (pour que l'UI construise « Le 27 de chaque mois · 12 fois, dernière le 27 oct. 2027 »).
- Démo : les paiements programmés de la maquette (Assurance auto −54,20 trimestriel le 30, Salaire +2 650 le 1er, Virement → Joint −400 le 1er, Loyer −890 le 2, Virement → Livret A −300 le 3 jusqu'à juin 2027, Électricité −78 tous les 2 mois le 5, Streaming −13,49 le 12, Box −29,99 le 15, Mobile −9,99 le 18 ; Joint : Panier bio −32 chaque jeudi, Assurance habitation −21,50 annuel le 10 déc. ; Livret A : Épargne auto +25 toutes les 2 semaines).

## Critères d'acceptation

- [ ] Mensuel le 31 janv. 2027 : 31 janv., 28 févr., 31 mars, 30 avr.
- [ ] Tous les 10 jours depuis le 27 nov. 2026, `count(3)` : 27 nov., 7 déc., 17 déc. ; `last` = 17 déc. 2026.
- [ ] Mensuel depuis le 27 nov. 2026 `until(27 nov. 2027)` : 13 occurrences.
- [ ] `occurrences(from, to)` ne renvoie que la fenêtre demandée ; `count` est respecté même si la fenêtre commence après le début.
- [ ] Toutes les 2 semaines = tous les 14 jours ; trimestriel = tous les 3 mois.

## Baseline

`just test-summary` (develop, après F02) : 40 passed, 0 failed.

## Seams

- **`lib/domain/recurrence/` (`Recurrence`, `Interval`, `RecurrenceEnd`, `RecurrencePreset`, `describe`)**, Dart pur : attrape les échéances (bornage en fin de mois, count/until, fenêtres `occurrences(from, to)`, `last`), les raccourcis (2 semaines = 14 jours, trimestriel = 3 mois) et la description structurée ; rate la base.
- **`ScheduledPaymentRepository` Drift sur une base en mémoire avec `DemoData.seed`** : attrape le stockage aller-retour d'une récurrence (intervalle + fin) et les 12 paiements programmés de la démo ; rate l'UI.

## Red

- Fichiers de test : `test/domain/recurrence_test.dart`, `test/data/scheduled_payments_test.dart`
- Lancer : `flutter test test/domain/recurrence_test.dart test/data/scheduled_payments_test.dart`
- API attendue (à créer à l'étape green) :
  - `lib/domain/recurrence/recurrence.dart` : `enum IntervalUnit { day, week, month }` ; `const Interval(int n, IntervalUnit unit)` (positionnels, assert n ≥ 1, égalité par valeur) ; `RecurrenceEnd` avec `const RecurrenceEnd.never()`, `RecurrenceEnd.until(DateTime)` (borne incluse), `RecurrenceEnd.count(int)` (assert n ≥ 1), égalité par valeur ; `Recurrence({required start, required interval, required end})` avec `DateTime? occurrence(int k)` (k à partir de 0, calculé depuis `start`, null au-delà de la fin), `List<DateTime> occurrences({required DateTime from, required DateTime to})` (from inclus, to exclus), `DateTime? last` ; `RecurrencePreset` : constantes `once, weekly, biweekly, monthly, quarterly, semiannual, yearly`, constructeur `RecurrencePreset.custom(int n, IntervalUnit unit)`, égalité par valeur, `Recurrence toRecurrence({required DateTime start, RecurrenceEnd end = const RecurrenceEnd.never()})` (`once` = une seule occurrence).
  - `lib/domain/recurrence/describe.dart` : `RecurrenceDescription describe(Recurrence r, {required DateTime today, int nextCount = 3})` ; `RecurrenceDescription { RecurrencePreset preset, Interval interval, RecurrenceEnd end, List<DateTime> nextOccurrences (à partir de today inclus, au plus nextCount), DateTime? last }` ; `preset` reconnaît 1 sem. = weekly, 2 sem. = biweekly, 1/3/6/12 mois = monthly/quarterly/semiannual/yearly, une occurrence unique = once, sinon `custom(n, unit)`.
  - `lib/domain/model/scheduled_payment.dart` : `enum ScheduledPaymentKind { bill, income, transfer, subscription }` ; `ScheduledPayment({id, accountId, amount (Money signé), categoryId?, label, kind, recurrence, toAccountId?})`.
  - `lib/domain/scheduled_payment_repository.dart` : `abstract interface class ScheduledPaymentRepository { Stream<List<ScheduledPayment>> watchAll({String? accountId}); Future<void> upsert(ScheduledPayment p); }` ; `lib/data/repositories/drift_scheduled_payment_repository.dart` : `DriftScheduledPaymentRepository(AppDatabase)`. `DemoData.seed` ajoute les 12 paiements de la démo (libellés exacts du ticket : « Assurance auto », « Salaire », « Virement → Joint », « Loyer », « Virement → Livret A », « Électricité », « Streaming », « Box », « Mobile », « Panier bio », « Assurance habitation », « Épargne auto » ; les starts doivent être ≤ le prochain échéancier attendu, p. ex. Loyer suivant le 2 déc. 2026).
- En échec : 2 fichiers (tous les tests qu'ils contiennent : 31 dans recurrence_test, 15 dans scheduled_payments_test), chacun en erreur de compilation :
  - `test/domain/recurrence_test.dart` — `lib/domain/recurrence/recurrence.dart` et `describe.dart` n'existent pas (Interval, RecurrenceEnd, Recurrence, RecurrencePreset, describe manquants) : bornage fin de mois, tous les 10 jours count(3), until → 13 occurrences, fenêtres + count, raccourcis, describe, égalité.
  - `test/data/scheduled_payments_test.dart` — `DriftScheduledPaymentRepository`, `ScheduledPayment`, `ScheduledPaymentKind` manquants : 12 paiements de la démo (comptes, montants, jours, fréquences, fin juin 2027, prochaines échéances, virements), aller-retour d'une récurrence (count / until / never), upsert, émission du stream.
- Le reste de la suite passe toujours : 40 passed (un `flutter test` global signale en plus les 2 fichiers qui ne compilent pas).

## Green

- Fichiers : `lib/domain/recurrence/{recurrence,describe}.dart`, `lib/domain/model/scheduled_payment.dart`, `lib/domain/scheduled_payment_repository.dart`, `lib/data/repositories/drift_scheduled_payment_repository.dart`, `lib/data/db/database.dart` (+ `database.g.dart`), `lib/data/demo/demo_data.dart`
- Changement : récurrence pure (bornage fin de mois, count/until, fenêtres, presets, describe) ; table `scheduled_payments`, schéma v2 avec `onUpgrade` (v1 → v2 crée la table) ; dépôt Drift ; 12 paiements de démo dans `DemoData.seed`.
- Suite : 86 réussis, 0 échoué (baseline 40 + 46 nouveaux).
- Correction review : migration v1 → v2 testée. `build.yaml` (dumps Drift, `schema_dir: drift_schemas/`), `drift_schemas/drift_schema_v{1,2}.json`, helpers générés dans `test/data/generated_migrations/` (exclu de l'analyse ; `just gen` les régénère et les formate), recette `just schema-dump` à lancer à chaque bump de `schemaVersion`, `test/data/migration_test.dart` (SchemaVerifier : v1 → v2, schéma validé, ligne `accounts` intacte, `scheduled_payments` vide). Suite : 87 réussis, 0 échoué ; `just lint` propre.
- Questions ouvertes : aucune

Correction vérifiée par l'orchestrateur (test de migration `SchemaVerifier` présent et vert) : ship.

## Answer

- Récurrences pures (`lib/domain/recurrence/`) : intervalle jours/semaines/mois, fin jamais / date (incluse) / nombre, bornage en fin de mois calculé depuis `start` (pas de dérive), raccourcis, `describe` structuré.
- `ScheduledPayment` + table (schéma v2, migration testée avec dumps `drift_schemas/` ; `just schema-dump` à chaque changement de version), 12 paiements programmés de la démo.
- Vérifié : 87 tests passés (baseline 40), lint propre.
