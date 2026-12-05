# Historique bancaire local et cas d'usage : lier, délier, ajouter

Status: resolved
Type: task
Blocked by: N01
UI: non

Spec : `../spec.md` (Note technique ; Lien opération ↔ transaction bancaire ; Ajouter comme nouvelle opération).

## À faire

- **Historique** : un provider qui suit (`Stream`, Drift) les transactions bancaires **stockées localement** (`BankTransactions`), tous comptes et tous statuts, avec l'opération qui porte chaque référence. **Aucun appel à `BankSource`** : l'historique ne change qu'à la synchro (bouton ou synchros automatiques existantes).
- **Lier** `(bankRef, entryId)` :
  - défait l'ancien lien des deux côtés ;
  - passe l'opération en `matched`, sauf `bank`, sans toucher à sa date ;
  - prend le montant de la banque **seulement** si l'appelant le demande (`correctAmount`), sinon lève une erreur typée si les montants diffèrent ;
  - met la transaction bancaire `done` et l'ancienne `pending`.
- **Délier** `(bankRef)` : retire la `bankReference`, `matched` repasse en `manual`, la transaction redevient `pending`.
- **Ajouter depuis la banque** `(bankRef)` : opération `bank`, liée, au montant, à la date et au compte de la banque, avec le libellé `normalizeLabel`. Catégorie : règle apprise, sinon Divers (dépense) ou Autre revenu (revenu). Refusé si la transaction est déjà liée.
- **Annuler** : chaque action rend de quoi revenir à l'état d'avant, pour le toast « Annuler » des écrans. Une seule transaction Drift par action.
- **Données de démo** : `DemoData` et `DemoBankSource` reprennent celles de la maquette (`BANK_HIST` et les opérations de `docs/product/maquette/index.html`, dont « Salle de sport » le 31 oct. et « Courses drive » le 17 nov.), stockées en base comme après une synchro. Les critères des tickets N03 à N06 s'appuient sur ces chiffres.
- Migration Drift : les transactions `ignored` repassent `pending`, puis le statut `ignored` disparaît du code.

## Code à supprimer dans ce ticket

- `settle(..., ignored:)`, `ignoredReferences`, la valeur `ignored` et ses usages.
- `matchEntryToBank` (`lib/application/sync.dart`) s'il fait doublon avec Lier : le rapprochement de la synchro appelle le nouveau cas d'usage.
- Tests qui figent ces symboles.

Une recherche des symboles retirés ne renvoie rien dans `lib/`, `test/` ni `integration_test/`.

## Critères d'acceptation

- [ ] Ouvrir l'historique n'appelle jamais `BankSource` (source simulée qui échoue si on l'appelle).
- [ ] Une synchro qui importe une transaction ⇒ le flux de l'historique émet la nouvelle ligne.
- [ ] Lier une transaction déjà liée à une autre opération ⇒ l'ancienne opération n'a plus de référence et repasse en `manual`. Jamais deux opérations avec la même `bankReference`.
- [ ] Lier −45,00 € à −54,00 € sans `correctAmount` ⇒ erreur, rien n'est écrit ; avec ⇒ l'opération vaut −54,00 € et le solde baisse de 9,00 €.
- [ ] Ajouter CB SNCF CONNECT PARIS ⇒ opération « SNCF Connect » en Transport (règle `CB SNCF*`), liée, de source `bank`.
- [ ] Annuler après chaque action ⇒ état strictement identique à avant.

## Baseline

`just test-summary` sur `d8bfa50` : `01:49 +1493: All tests passed!`

## Seams

1. **Cas d'usage et providers de `lib/application/`** dans un `ProviderContainer` (Drift en mémoire, `Clock` fixe, `BankSource` simulée — qui échoue si on l'appelle pour l'historique, `DemoBankSource` pour la synchro) : provider d'historique (flux, opération porteuse de chaque référence, aucune lecture de `BankSource`, nouvelle ligne après `runSync`), Lier / Délier / Ajouter depuis la banque (liens des deux côtés, sources, `correctAmount` et erreur typée sans écriture, solde, catégorie par règle apprise ou Divers / Autre revenu, refus si déjà liée), Annuler (état strictement identique), et le rapprochement de la synchro passé par Lier. Attrape tous les comportements du ticket au niveau où l'UI les consommera ; rate la migration de schéma.
2. **Migration Drift de `lib/data/db/`** (base en mémoire ouverte à l'ancienne version de schéma, puis migrée) : les lignes `ignored` repassent `pending`. Attrape la migration ; rate tout le reste.
3. **`DemoData` / `DemoBankSource` chargées en base** (comme `pumpApp`), lues par le provider d'historique : présence des transactions `BANK_HIST` de la maquette, « Salle de sport » le 31 oct., « Courses drive » le 17 nov., stockées comme après une synchro. Attrape l'écart des données de démo avec la maquette ; rate la logique des cas d'usage.

## Red

- Fichiers de test : `test/application/bank_links_test.dart`, `test/data/ignored_migration_test.dart`, `test/data/demo/demo_bank_history_test.dart`, helper `test/helpers/bank_links_setup.dart`
- Lancer : `timeout 120 flutter test test/application/bank_links_test.dart test/data/ignored_migration_test.dart test/data/demo/demo_bank_history_test.dart`
- Symboles attendus (à créer dans `lib/application/bank_links.dart`) : `bankHistoryProvider` (`StreamProvider<List<BankHistoryItem>>`, `BankHistoryItem{bank: BankTransaction, entry: Transaction?}`), `linkBankTransactionProvider` (`(bankRef, entryId, {correctAmount=false}) -> Future<Future<void> Function()>`, l'annulation est le retour), `unlinkBankTransactionProvider` (`(bankRef)`), `addFromBankProvider` (`(bankRef)`), toutes trois rendent la fonction d'annulation ; erreurs typées `AmountMismatch` et `BankAlreadyLinked` dans `lib/domain/budget_error.dart`.
- Migration : le test migre v10 vers v11 (`schemaVersion` 11) ; green doit régénérer le dump `test/data/generated_migrations/schema_v11.dart` et `schema.dart` (drift_dev schema dump/generate).
- Démo : `DemoData.seed` stocke en base les 14 transactions `BANK_HIST` (références libres, mais les mêmes que celles servies par `DemoBankSource`, comptes courant et joint) et les 14 opérations de la maquette ; les ids/dates sont dans le test.
- Point à trancher : le critère d'acceptation dit « SNCF Connect » mais le ticket demande le libellé `normalizeLabel` ; le test attend `SNCF CONNECT PARIS`.
- En échec : 20 tests (3 fichiers, aucun ne compile ou ne passe avant implémentation)
  - bank_links_test (16, erreur de compilation : `bank_links.dart`, `bankHistoryProvider`, `linkBankTransactionProvider`, `unlinkBankTransactionProvider`, `addFromBankProvider`, `AmountMismatch`, `BankAlreadyLinked` n'existent pas) : historique sans appel à `BankSource` et avec l'opération porteuse ; flux qui émet après `runSync` ; Lier passe `matched` et garde la date ; Lier garde `bank` ; Lier défait l'ancien lien côté opération ; Lier défait l'ancien lien côté banque (`pending`) ; écart de montant sans `correctAmount` lève et n'écrit rien ; avec `correctAmount` solde −9,00 € ; annuler Lier (état identique) ; Délier `matched` → `manual` + `pending` ; Délier garde `bank` ; annuler Délier ; Ajouter SNCF (règle `CB SNCF*`, Transport, liée, `bank`) ; Ajouter sans règle Divers / Autre revenu ; Ajouter refusé si déjà liée ; annuler Ajouter
  - ignored_migration_test (1) — `migrateAndValidate(db, 11)` échoue : pas de schéma v11, les lignes `ignored` ne repassent pas `pending`
  - demo_bank_history_test (3, compilation : `bank_links.dart` absent) : 14 transactions BANK_HIST en base avec leurs opérations porteuses ; opérations de la maquette dont Salle de sport (31 oct.) et Courses drive (17 nov.) ; `DemoBankSource` sert les mêmes références que la base

## Comments

- Libellé de « Ajouter depuis la banque » : le spec et le ticket demandent `normalizeLabel` ; « SNCF Connect » du critère est le nom `nice` écrit à la main dans la maquette. On suit `normalizeLabel` : `SNCF CONNECT PARIS`.

## Green

- Fichiers : lib/application/bank_links.dart (nouveau), lib/application/{sync,gap_review}.dart, lib/domain/{budget_error,bank_sync_repository}.dart, lib/domain/reconciliation/reconciliation.dart (`proposedCategory` remontée du UI), lib/data/repositories/drift_bank_sync_repository.dart, lib/data/db/database.dart (v11), lib/data/demo/{demo_data,demo_bank_source,history}.dart, lib/ui/screens/gap/*, ARB (clé `gapIgnoredAtSync` retirée), drift_schemas/drift_schema_v11.json, test/data/generated_migrations/{schema,schema_v11}.dart
- Changement : cas d'usage Lier/Délier/Ajouter/Annuler et historique en flux (sans BankSource) ; `ignored`, `ignoredReferences`, `matchEntryToBank` supprimés (la décision `ignore` de la synchro devient `settle`) ; migration v10 vers v11 ; démo = 14 BANK_HIST (refs `demo-k1..k14`, toutes `done`) + opérations de la maquette (soldes d'ouverture 1 542,29 € / Livret 8 120 € pour garder les soldes courants), servies aussi par `DemoBankSource`.
- Suite : 1513 réussis, 0 échec (baseline 1493, +20 nouveaux) ; `just lint` propre.
- Questions ouvertes : tests E2E (`integration_test/`) non relancés, ils dépendent des chiffres de démo.

## Review

Verdict `ship` après une passe `fix first` : E2E `restore_backup` (23 opérations, assertion « Pharmacie du Marché » avant/après) et `period` (semaine du 23 au 29 nov. : 117,39 €) mis aux chiffres de la nouvelle démo, état vide du filtre Virements rétabli (compte Joint), `find(reference, {accountId})`. Consider restants : `_with` / sentinelle `_keep` remplaçables par un `copyWith` sur `Transaction` ; `_carriers` relit toutes les opérations au lieu d'une requête par référence.

## Answer

- **Construit** : `lib/application/bank_links.dart` — `bankHistoryProvider` (flux Drift des `BankTransactions` stockées, tous comptes et statuts, avec l'opération porteuse ; aucun appel à `BankSource`), et les cas d'usage Lier (`correctAmount`, sinon `AmountMismatch`), Délier, Ajouter depuis la banque (source `bank`, libellé `normalizeLabel`, catégorie par règle apprise sinon Divers / Autre revenu, `BankAlreadyLinked` si déjà liée). Chacun tient dans une transaction Drift et rend sa fonction d'annulation.
- **Supprimé** : `settle(..., ignored:)`, `ignoredReferences`, le statut `ignored`, `matchEntryToBank`, la clé l10n `gapIgnoredAtSync`. Le rapprochement de la synchro et `gap_review` passent par Lier. Migration Drift v10 → v11 : `ignored` → `pending`.
- **Démo** : `DemoData` stocke les 14 lignes `BANK_HIST` de la maquette (`demo-k1..k14`, servies aussi par `DemoBankSource`) et les opérations de la maquette, dont Salle de sport (31 oct.) et Courses drive (17 nov.). Soldes d'ouverture ajustés (courant 1 542,29 €, Livret 8 120 €) pour garder les soldes courants ; les tests existants qui figeaient les anciens chiffres de démo ont été mis à jour à intention constante.
- **Décisions** : libellé d'Ajouter = `normalizeLabel` (`SNCF CONNECT PARIS`), pas le « SNCF Connect » écrit à la main dans la maquette. `allowMismatch` reste interne (synchro). `find` d'une référence accepte un `accountId` optionnel.
- **Vérifié** : `just test-summary` `+1515: All tests passed!` (baseline 1493, +22) ; `just lint` propre ; `just e2e-summary` `+61: All tests passed!`.
