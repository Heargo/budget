# Historique bancaire de la période et actions du pointage (application)

Status: resolved
Type: task
Blocked by: Q01
UI: non

Spec : `../spec.md` (Entrées et périmètre, Actions).

## À faire

- `lib/application/gap_review.dart` : un notifier par compte (`gapReviewProvider.family(accountId)`) qui tient la période (`from`, défaut 1er du mois du `Clock`), la tolérance (7), les paires refusées (en mémoire, le temps de l'écran), charge l'historique (`BankSource.fetchTransactions(accountId, from, today)` + `fetchBalance`), le fusionne avec `BankTransactions` par référence, lit les saisies et le solde app, et expose `AsyncValue<GapReviewState>` (pointage + décomposition + soldes + `canGoBack`, faux quand la banque n'a rien renvoyé avant `from`).
- Méthodes : `setTolerance`, `goBackOneMonth`, `confirm(entry, bank)`, `reject(entry, bank)`, `unlink(entry, bank)`, `link(entry, bank)` (montant de la banque), `addFromBank(bank, categoryId)`, `moveToAccount(entry, accountId)` (virement : la jambe de ce compte, refusé si l'autre compte est l'autre jambe), `delete(entry)`, `finish()`.
- Lier / ajouter : saisie `matched` + `bankReference` + montant banque, ou nouvelle opération `_fromBank` ; transaction bancaire enregistrée ou passée en `done` ; item de Régularisation ouvert qui la vise fermé. Réutiliser `_match` / `_fromBank` de `sync.dart` (les rendre partageables plutôt que dupliquer).
- `finish()` : lie les paires `pointed`, ferme le `BalanceGapItem` du compte (décision `explained`, nouvelle valeur de `ReconciliationDecision`), invalide `openItemsProvider`.
- Accès bancaire expiré (`BankAuthExpired`) ⇒ état d'erreur typé, rien d'écrit.

## Critères d'acceptation

- [x] `FakeBankSource` avec l'historique de la maquette, `Clock` au 27/11/2026 ⇒ décomposition +84,60 € comme Q01 ; `goBackOneMonth` ⇒ source appelée depuis le 01/10, avant la période 0.
- [x] Une transaction déjà en base au statut `ignored` et renvoyée par la source ⇒ une seule ligne manquante, marquée ignorée.
- [x] `link` d'une saisie à −45,00 avec une transaction à −54,00 ⇒ saisie `matched`, montant −54,00, `bankReference` posée, transaction `done`, solde app −9,00.
- [x] `addFromBank` d'une transaction qui a un `NewTransactionItem` ouvert ⇒ opération source banque, item fermé.
- [x] `moveToAccount` de Kebab vers Compte joint ⇒ soldes des deux comptes mis à jour, la ligne quitte le pointage.
- [x] `finish` ⇒ paires pointées en `matched`, `BalanceGapItem` fermé.
- [x] `BankAuthExpired` à l'ouverture ⇒ erreur typée, aucune écriture.

## Baseline

`just test-summary` : `+1362` après Q01 (un test `enable_banking_client_test` « another 400 error stays BankUnavailable » instable sous charge, vert seul).

## Seams

1. **`gapReviewProvider(accountId)` de `lib/application/gap_review.dart` dans un `ProviderContainer`** (base Drift en mémoire chargée avec `DemoData`, `FakeBankSource` qui sert l'historique et le solde de la maquette, `Clock` fixe au 27/11/2026) : attrape le chargement de la période (appels à la source, fusion avec `BankTransactions` par référence, statut ignoré), l'état exposé (pointage, décomposition, soldes, `canGoBack`), chaque méthode (`setTolerance`, `goBackOneMonth`, `confirm`, `reject`, `unlink`, `link`, `addFromBank`, `moveToAccount`, `delete`, `finish`) par ses effets en base (saisies, transactions bancaires, items de Régularisation, soldes) et l'erreur typée `BankAuthExpired` sans écriture. Rate : l'écran (Q03-Q05).
2. **Tests existants de `sync.dart`** (inchangés) : garde-fou si `_match` / `_fromBank` sont rendus partageables. Rate : rien de neuf.

## Red

- Fichiers de test : `test/application/gap_review_test.dart`, `test/helpers/gap_review_setup.dart` (`BalancedBankSource` : `FakeBankSource` avec solde, accès expiré ; scénario de la maquette sur Compte courant, solde app 2 148,62 €, banque 2 064,02 €)
- Lancer : `timeout 120 flutter test test/application/gap_review_test.dart 2>&1 | tail -30`
- En échec : 17 tests, tous pour la même raison au rouge (`lib/application/gap_review.dart` n'existe pas : `gapReviewProvider`, `GapReviewState`, `GapReviewNotifier` manquants) :
  - asks the bank from the 1st of the month and breaks the gap down — chargement, appel source dès le 01/11, décomposition 8460 / 8840 / -950 / -3930 / 4500
  - nothing is written until the user acts — aucune écriture à l'ouverture
  - a bank transaction ignored at sync is one missing line, marked ignored — une ligne, `ignoredReferences == {'b9'}`
  - an expired bank access is a typed error and writes nothing — `BankAuthExpired`, aucune écriture
  - going back one month asks the bank from 1 October — `goBackOneMonth`, source depuis le 01/10, avant la période 0
  - canGoBack turns false once the bank returns nothing earlier — faux après retour à septembre (rien avant)
  - a tolerance of 3 days leaves Amazon, 4 days away, missing — `setTolerance(3)`
  - confirm links the entry to the bank transaction — saisie `matched`, transaction `done`
  - reject proposes the pair no more and writes nothing
  - unlink frees both lines of a pointed pair, without writing
  - link takes the bank amount: -45,00 against -54,00 — `matched`, -54,00, `done`, solde app 2 094,62 € (soit -9,00)
  - link closes the open item aiming at the bank transaction
  - addFromBank creates a bank entry and closes its open item — source `bank`, `NewTransactionItem` fermé
  - moveToAccount sends the entry to the joint account — Kebab vers Compte joint, soldes à jour
  - moveToAccount is refused when the other leg of a transfer is there — lève une erreur, saisie inchangée
  - delete removes the entry and its amount from the balance
  - finish links the pointed pairs and closes the balance gap item — paires `matched`, item résolu avec la décision `explained`

Noms d'API supposés par les tests (à respecter au green) : `GapReviewState { review, breakdown, appBalance, bankBalance, from, toleranceDays, canGoBack, ignoredReferences }` ; `GapReviewNotifier` avec `setTolerance(int)`, `goBackOneMonth()`, `confirm/reject/unlink/link(Transaction, BankTransaction)`, `addFromBank(BankTransaction, String)`, `moveToAccount(Transaction, String)`, `delete(Transaction)`, `finish()`, toutes `Future`. `canGoBack` : faux quand le dernier mois ajouté par `goBackOneMonth` n'a rien rapporté de la banque.

## Green

- Fichiers : `lib/application/gap_review.dart` (nouveau), `lib/application/sync.dart`, `lib/domain/bank_sync_repository.dart`, `lib/data/repositories/drift_bank_sync_repository.dart`, `lib/domain/budget_error.dart`, `lib/ui/screens/sync/sync_screen.dart`
- Changement : `gapReviewProvider` (AsyncNotifier autoDispose famille) charge la source depuis le 1er du mois, fusionne avec `BankTransactions` (`known`, `ignoredReferences` ajoutés au dépôt) et expose pointage, décomposition et soldes ; méthodes du ticket, `link`/`finish` via `matchEntryToBank` / `entryFromBank` (ex-`_match` / `_fromBank` de `sync.dart`, rendus publics). `ReconciliationDecision.explained` ajouté (décision stockée en texte : ni migration Drift ni changement de sauvegarde JSON ; `sync_screen` lui donne le texte de `acknowledge`). Nouvelle erreur `TransferLegConflict` pour `moveToAccount`.
- Suite : `just test-summary` +1382, 0 échec (baseline +1362 + 17 nouveaux tests ; plus quelques tests ajoutés entre-temps) ; `just lint` propre ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Answer

- `lib/application/gap_review.dart` : `gapReviewProvider(accountId)` (AsyncNotifier autoDispose, famille) charge l'historique de la source depuis le 1er du mois du `Clock` (`fetchTransactions` + `fetchBalance`), le fusionne avec `BankTransactions` par référence (`known`, `ignoredReferences` ajoutés au dépôt de synchro), lit saisies et solde app et expose `GapReviewState` (pointage, décomposition, soldes, période, tolérance, `canGoBack`, références ignorées).
- Méthodes : `setTolerance`, `goBackOneMonth`, `confirm` / `link` (montant de la banque, `matched`, transaction `done`, item ouvert fermé), `reject` / `unlink` (paire refusée en mémoire), `addFromBank`, `moveToAccount` (refusé par `TransferLegConflict` quand l'autre jambe est sur le compte cible), `delete`, `finish` (paires pointées liées, `BalanceGapItem` fermé en `ReconciliationDecision.explained`).
- `sync.dart` : `_match` / `_fromBank` rendus publics (`matchEntryToBank`, `entryFromBank`), sans doublon. `explained` est stocké en texte : ni migration Drift ni changement de la sauvegarde JSON.
- `BankAuthExpired` à l'ouverture : erreur typée, rien n'est écrit.
- Vérifié : 17 tests de `test/application/gap_review_test.dart` verts, `just test-summary` +1382 (baseline +1362), `just lint` propre. Review : ship.
