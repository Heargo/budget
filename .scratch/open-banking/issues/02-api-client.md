# Client Enable Banking

Status: ready-for-agent
Type: task
Blocked by: B01
UI: non

Spec: `../spec.md`

## À faire

- Revérifier la doc officielle de l'API (spec) et noter les écarts dans le ticket.
- `lib/data/banking/` : JWT RS256 construit à la main (en-tête et claims en base64url) et signé par `BankingKey.sign` (B01), la clé privée n'étant jamais accessible, `EnableBankingClient` (`listAspsps`, `startAuth`, `createSession`, `getSession`, `getBalances`, `getTransactions` avec pagination), erreurs typées (`BankAuthExpired`, `BankRateLimited`, `BankUnavailable`), mapping vers `BankTransaction`.
- Réponses JSON d'exemple dans `test/fixtures/enable_banking/` (forme de la doc, données fictives).

## Critères d'acceptation

- [ ] Le JWT produit a l'en-tête `kid`, `alg: RS256` et les claims du spec ; signé par le fake `BankingKey`, il est vérifiable avec la clé publique de test.
- [ ] `AuthDenied` à la signature → aucune requête HTTP envoyée.
- [ ] `getTransactions` suit `continuation_key` jusqu'au bout (3 pages → toutes les transactions).
- [ ] DBIT → montant négatif en centimes ; libellé construit selon le spec.
- [ ] 401 → `BankAuthExpired` ; 429 → `BankRateLimited`.

## Comments

- (Z02, 2026-11-27) `bankSourceProvider` (`lib/application/providers.dart`) rend un `FakeBankSource` vide par défaut : le remplacer par le client Enable Banking ici, et lever une erreur hors tests si aucune source réelle n'est configurée.
