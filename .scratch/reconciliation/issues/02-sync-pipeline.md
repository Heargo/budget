# Synchro : import, déduplication, application des décisions

Status: ready-for-agent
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

- [ ] Deux `runSync` successifs sur les mêmes données n'importent rien la seconde fois.
- [ ] Les 5 décisions principales ont chacune leur test d'effet en base (ex. « Corriger » met la saisie à −54,00 et la passe en `matched`).
- [ ] « Lier + créer une règle » ajoute la règle et l'applique à la synchro suivante.
- [ ] Un item résolu ne revient pas.
