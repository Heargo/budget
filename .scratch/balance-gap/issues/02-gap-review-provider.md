# Historique bancaire de la période et actions du pointage (application)

Status: ready-for-agent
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

- [ ] `FakeBankSource` avec l'historique de la maquette, `Clock` au 27/11/2026 ⇒ décomposition +84,60 € comme Q01 ; `goBackOneMonth` ⇒ source appelée depuis le 01/10, avant la période 0.
- [ ] Une transaction déjà en base au statut `ignored` et renvoyée par la source ⇒ une seule ligne manquante, marquée ignorée.
- [ ] `link` d'une saisie à −45,00 avec une transaction à −54,00 ⇒ saisie `matched`, montant −54,00, `bankReference` posée, transaction `done`, solde app −9,00.
- [ ] `addFromBank` d'une transaction qui a un `NewTransactionItem` ouvert ⇒ opération source banque, item fermé.
- [ ] `moveToAccount` de Kebab vers Compte joint ⇒ soldes des deux comptes mis à jour, la ligne quitte le pointage.
- [ ] `finish` ⇒ paires pointées en `matched`, `BalanceGapItem` fermé.
- [ ] `BankAuthExpired` à l'ouverture ⇒ erreur typée, aucune écriture.
