# Client Enable Banking

Status: resolved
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

- (Red, 2026-11-29) Doc officielle non revérifiée : `enablebanking.com` est refusé par le proxy de la session (403) et il n'y a pas d'outil web. Les noms de champs des fixtures viennent de la doc telle que connue (`aspsps[].name/country`, `/auth` → `url`, `/sessions` → `session_id` + `accounts[].uid`, `balances[].balance_amount.amount` (chaîne décimale) + `balance_type`, `transactions[]` avec `transaction_amount`, `credit_debit_indicator`, `remittance_information` (liste), `continuation_key`). À revérifier au green ou en review, écarts à noter ici.
- (Red) `http` n'est pas dans `pubspec.yaml` : l'ajouter en dépendance (`flutter pub add http`), les tests importent `package:http/http.dart` et `package:http/testing.dart`.
- (Red) API publique fixée par les tests : `buildBankingJwt({key, applicationId, clock}) → Future<String>` (`banking_jwt.dart`) ; `mapBankTransaction(Map<String, dynamic>, {accountId}) → BankTransaction` (`banking_mapping.dart`, date en `DateTime(y, m, d)` locale) ; `EnableBankingClient({http, key, applicationId, clock})` (`enable_banking_client.dart`) avec `listAspsps(country) → List<{name, country}>`, `startAuth({aspspName, aspspCountry, state, redirectUrl, validUntil}) → {url}`, `createSession(code) → {sessionId, accounts[{uid}]}`, `getSession(id)`, `getBalances(uid) → List<{type, amount: Money}>`, `getTransactions(uid, {from, to}) → List<BankTransaction>` ; erreurs `BankAuthExpired`, `BankRateLimited`, `BankUnavailable` dans `lib/domain/budget_error.dart`. `valid_until` sérialisé en UTC `2027-05-20T10:00:00Z` ; `date_from`/`date_to` en `AAAA-MM-JJ`.
- (Green) Doc officielle toujours non revérifiée (réseau bloqué) : champs de `/auth` (`psu_type: personal` ajouté au corps par prudence), pagination `continuation_key`, limites, à revérifier avant la mise en production. Z02 : `bankSourceProvider` laissé sur `FakeBankSource` ; son remplacement relève de B04 (`EnableBankingSource`).

## Baseline

`just test-summary` : All tests passed! (901 tests, après B01)

## Seams

1. **JWT** (`lib/data/banking/`, fonction ou type public) signé par `FakeBankingKey` : en-tête `alg: RS256`, `typ: JWT`, `kid` = id d'application ; claims `iss`, `aud`, `iat`, `exp` (≤ 1 h, `Clock` fixe) ; signature vérifiable avec la clé publique de test. Attrape le format ; rate le Keystore réel.
2. **`EnableBankingClient` derrière un `MockClient`** (`package:http/testing.dart`) avec les réponses de `test/fixtures/enable_banking/` : chaque méthode envoie le bon chemin et l'en-tête `Authorization: Bearer` ; `AuthDenied` à la signature → aucune requête ; `getTransactions` suit `continuation_key` (3 pages) ; 401 → `BankAuthExpired`, 429 → `BankRateLimited`, 5xx/réseau → `BankUnavailable`. Attrape le protocole ; rate les écarts avec la vraie API.
3. **Mapping vers `BankTransaction`** (fonction publique) : DBIT → montant négatif en centimes, date `transaction_date` › `value_date` › `booking_date`, référence `entry_reference` › `transaction_id`, libellé `remittance_information` jointes › `creditor.name`/`debtor.name`. Attrape les règles du spec.

## Red

- Fichiers de test : `test/data/banking/banking_jwt_test.dart`, `test/data/banking/banking_mapping_test.dart`, `test/data/banking/enable_banking_client_test.dart`, `test/helpers/enable_banking_fixtures.dart`, fixtures `test/fixtures/enable_banking/*.json`
- Lancer : `timeout 120 flutter test test/data/banking/banking_jwt_test.dart test/data/banking/banking_mapping_test.dart test/data/banking/enable_banking_client_test.dart`
- En échec : 3 fichiers (23 tests), aucun ne compile
  - `banking_jwt_test.dart` (4 tests : en-tête, claims, base64url, signature vérifiée par openssl) — `banking_jwt.dart` / `buildBankingJwt` n'existent pas
  - `banking_mapping_test.dart` (8 tests : DBIT/CRDT, centimes, date, référence, libellés) — `banking_mapping.dart` / `mapBankTransaction` n'existent pas
  - `enable_banking_client_test.dart` (11 tests : 6 méthodes, AuthDenied sans requête, 401, 429, 5xx, réseau) — `enable_banking_client.dart`, les erreurs `Bank*` n'existent pas et `http` n'est pas une dépendance

## Green

- Fichiers : `pubspec.yaml`, `pubspec.lock`, `lib/domain/budget_error.dart`, `lib/data/banking/banking_jwt.dart`, `lib/data/banking/banking_mapping.dart`, `lib/data/banking/enable_banking_client.dart`
- Changement : `http` ajouté ; JWT RS256 construit à la main et signé par `BankingKey.sign` ; mapping `mapBankTransaction` (montant parsé en centimes sans double) ; `EnableBankingClient` (6 méthodes, pagination `continuation_key`, signature avant toute requête) ; erreurs `BankAuthExpired`, `BankRateLimited`, `BankUnavailable`.
- Suite : 924 réussis, 0 échoué (baseline 901 + 23 tests du ticket)
- Questions ouvertes : doc Enable Banking à revérifier ; Z02 reporté à B04

## Review

Verdict : ship (aucun must fix). Considers appliqués : corps 2xx mal formé → `BankUnavailable`, pagination protégée (clé répétée ou > 100 pages → `BankUnavailable`), date/référence absentes → `BankUnavailable`.

## Answer

- `lib/data/banking/banking_jwt.dart` : `buildBankingJwt` — JWT RS256 construit à la main (base64url sans padding), `kid` = id d'application, `iss`/`aud`/`iat`/`exp` (1 h), signé par `BankingKey.sign` ; jamais loggé ni écrit.
- `lib/data/banking/enable_banking_client.dart` : `listAspsps`, `startAuth`, `createSession`, `getSession`, `getBalances`, `getTransactions` (suit `continuation_key`). La signature précède toute requête (`AuthDenied` → aucun envoi). 401 → `BankAuthExpired`, 429 → `BankRateLimited`, 5xx/réseau/réponse mal formée → `BankUnavailable` (`budget_error.dart`).
- `lib/data/banking/banking_mapping.dart` : `mapBankTransaction` selon le spec, montants en centimes sans `double`.
- Fixtures `test/fixtures/enable_banking/` (forme connue de la doc, données fictives).
- **Doc officielle non revérifiée** : `enablebanking.com` est bloqué dans le conteneur de dev. À confronter avec la vraie API au premier essai (B03/B04) ; `psu_type: personal` ajouté au corps de `/auth` sans source.
- `bankSourceProvider` : remplacement reporté à B04 (noté dans son ticket).
- Vérifié : `just test-summary` 924 verts (baseline 901), `just lint` propre.
