# Synchro : import, déduplication, application des décisions

Status: resolved
Type: task
Blocked by: Z01
UI: non

Spec: `../spec.md`

## À faire

- Interface `BankSource` (`fetchTransactions(account, from, to)`, `fetchBalance(account)`), `FakeBankSource`.
- Tables `bank_transactions`, `reconciliation_items` (état ouvert/résolu + décision), `learned_rules`, `sync_state` (dernière synchro).
- Cas d'usage `runSync()` : récupère depuis la dernière synchro − 7 jours, déduplique par référence, applique les auto-rapprochements (la saisie passe en `matched`), crée les items, enregistre la date.
- Cas d'usage `resolveItem(item, decision)` pour chaque décision du spec (crée/modifie/lie des transactions, crée une règle).

## Critères d'acceptation

- [x] Deux `runSync` successifs sur les mêmes données n'importent rien la seconde fois.
- [x] Les 5 décisions principales ont chacune leur test d'effet en base (ex. « Corriger » met la saisie à −54,00 et la passe en `matched`).
- [x] « Lier + créer une règle » ajoute la règle et l'applique à la synchro suivante.
- [x] Un item résolu ne revient pas.

## Baseline

`just test-summary` (develop, après Z01) : 324 passed, 0 failed. `just e2e-summary` : 16 passed.

## Seams

- **Cas d'usage `runSync()` et `resolveItem(item, decision)`** de `lib/application/` dans un `ProviderContainer` (base Drift en mémoire avec `DemoData`, `Clock` fixe, `BankSource` remplacé par `FakeBankSource` alimenté depuis `test/fixtures/bank/*.json` — la source bancaire est la frontière, comme le HTTP Enable Banking) : attrape la déduplication par référence sur deux synchros, la fenêtre « dernière synchro − 7 jours », les auto-rapprochements (saisie en `matched`), les items créés, chacune des décisions avec son effet en base (ex. « Corriger » → saisie à −54,00 et `matched`), « Lier + créer une règle » appliquée à la synchro suivante, un item résolu qui ne revient pas ; rate l'UI (Z03) et le vrai client bancaire (B).
- **Dépôts Drift** (`bank_transactions`, `reconciliation_items`, `learned_rules`, `sync_state`) sur base en mémoire, seulement si un comportement n'est pas atteignable par le seam précédent (ex. contrainte d'unicité de la référence par compte).

## Red

- Fichiers de test : `test/application/sync_test.dart`, `test/helpers/bank_fixtures.dart`, `test/fixtures/bank/five_cases.json`
- Lancer : `timeout 120 flutter test test/application/sync_test.dart`
- En échec : 13 tests, tous par symboles manquants (le fichier ne compile pas). Symboles attendus :
  - `package:budget/application/sync.dart` : `runSyncProvider` (`Provider` d'une fonction `Future<SyncResult> Function()`, `SyncResult.imported` = nombre de transactions bancaires nouvelles), `resolveItemProvider` (fonction `(ReconciliationItem, ReconciliationDecision, {String? categoryId})`), `openItemsProvider` (`StreamProvider<List<ReconciliationItem>>`, items ouverts seulement), enum `ReconciliationDecision { add, ignore, correctToBank, keepEntry, link, linkAndLearn, linkAsTransfer, separate, paidInCash, deleteEntry }`.
  - `bankSourceProvider` dans `package:budget/application/providers.dart`.
  - `package:budget/data/banking/fake_bank_source.dart` : `FakeBankSource({transactions})`, `add(BankTransaction)`, `requests` (liste mutable de `({String accountId, DateTime from, DateTime to})`), qui filtre par compte et par fenêtre de date de réservation (bornes incluses). `BankSource` (`fetchTransactions(accountId, from, to)`, `fetchBalance(accountId)`) est libre d'emplacement.
  - Tests : auto-rapprochement + 5 items ; deuxième sync sans import ; fenêtre dernière synchro − 7 jours ; Ajouter ; Ignorer (ne revient pas) ; Corriger (−54,00, matched) ; Garder la saisie (−45,00, matched, lié) ; Lier (sans règle) ; Lier + règle (appliquée à la synchro suivante) ; Lier en virement (paire, transferId commun) ; Séparer ; Payé en espèces (ne revient pas) ; Supprimer.

## Green

- Fichiers : `lib/application/sync.dart`, `lib/application/providers.dart`, `lib/domain/bank_source.dart`, `lib/domain/bank_sync_repository.dart`, `lib/data/banking/fake_bank_source.dart`, `lib/data/repositories/drift_bank_sync_repository.dart`, `lib/data/db/database.dart` (+ `.g.dart`), `drift_schemas/drift_schema_v5.json`, `test/data/generated_migrations/schema.dart` et `schema_v5.dart` (générés par `just gen`)
- Changement : schemaVersion 5 (tables `bank_transactions`, `reconciliation_items`, `learned_rules`, `sync_state`, migration `from < 5`). `runSync` récupère depuis dernière synchro − 7 jours (30 jours à la première), déduplique par (compte, référence), relance le moteur `reconcile` sur les transactions bancaires en attente et les saisies `manual` (hors « payé en espèces »), applique les auto-rapprochements, remplace les items ouverts, enregistre la date. `resolveItem` applique chacune des 10 décisions puis ferme l'item ; `openItemsProvider` relit les items ouverts.
- Suite : 337 réussis / 0 échoué (baseline 324 + 13 nouveaux) ; lint propre ; aucun fichier de test écrit à la main modifié.
- Questions ouvertes : `bankSourceProvider` retourne un `FakeBankSource` vide par défaut en attendant le client Enable Banking (ticket B). `link` prend le premier candidat (le choix parmi plusieurs relève de Z03).

## Review

Verdict : ship. Must fix : aucun. Vérifié : déduplication (compte, référence) par contrainte d'unicité, `runSync` idempotent, chaque décision conforme au spec, migration v5 sans perte (4 `createTable`). Consider reportés dans `.scratch/FOLLOWUPS.md` (migrations v3→v4 et v4→v5 non testées, items résolus réinsérables, `resolveItem` sans garde, `linkAndLearn` sans catégorie) ; note ajoutée au ticket B02 pour remplacer le `FakeBankSource` vide par défaut.

## Answer

- Domaine : interface `BankSource` (`lib/domain/bank_source.dart`), `BankSyncRepository`.
- Données : schemaVersion 5, tables `bank_transactions`, `reconciliation_items`, `learned_rules`, `sync_state` (dump `drift_schemas/drift_schema_v5.json`) ; `FakeBankSource` (`lib/data/banking/`), `DriftBankSyncRepository`.
- Application (`lib/application/sync.dart`) : `runSync` (depuis la dernière synchro − 7 jours, 30 jours la première fois ; déduplication ; moteur `reconcile` sur les transactions bancaires en attente et les saisies `manual` ; auto-rapprochements ; items ouverts remplacés ; date enregistrée), `resolveItem` pour les 10 décisions (`ReconciliationDecision`), `openItemsProvider`. Choix : « Garder la saisie » passe la saisie en `matched` ; « Lier » seul ne crée pas de règle.
- `bankSourceProvider` rend un `FakeBankSource` vide par défaut jusqu'au client Enable Banking (B02).
- Vérifié : 337 passed (baseline 324), `just lint` propre, `just e2e-summary` 16/16. Pas d'UI.
