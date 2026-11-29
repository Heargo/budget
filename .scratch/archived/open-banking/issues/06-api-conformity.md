# Conformité à la doc Enable Banking

Status: resolved
Type: task
Blocked by: B05
UI: non

Spec: `../../archived/open-banking/spec.md` ; doc officielle (API reference, PDF fourni le 2026-11-29)

## Contexte

Relecture de la doc officielle après B01–B05 (inaccessible depuis le conteneur de dev pendant ces tickets). La structure (JWT, `/auth`, `/sessions`, soldes, transactions, pagination) est conforme ; ces écarts restent.

## À faire

- **Durée du consentement** : `access.valid_until` ne doit pas dépasser maintenant + `maximum_consent_validity` (secondes, champ requis de l'ASPSP dans `GET /aspsps`). Demander min(180 jours, `maximum_consent_validity`) de la banque choisie.
- **Statut des transactions** : `status` est requis (`BOOK`, `PDNG`, `CNCL`, `RJCT`, `HOLD`, `SCHD`, `OTHR`). N'importer que `BOOK` : les autres sont ignorées (pas d'erreur).
- **Référence et dates optionnelles** : `entry_reference`, `transaction_id`, `booking_date`, `value_date`, `transaction_date` sont tous optionnels. Sans référence : référence de repli stable calculée (compte, date, montant, libellé), identique d'une synchro à l'autre. Sans aucune date : la transaction est ignorée. Une transaction incomplète ne fait jamais échouer toute la synchro.
- **Types de solde** : 13 types possibles (`CLAV`, `CLBD`, `FWAV`, `INFO`, `ITAV`, `ITBD`, `OPAV`, `OPBD`, `OTHR`, `PRCD`, `VALU`, `XPCD`). Ordre de préférence : `CLBD` › `ITBD` › `CLAV` › `ITAV` › `XPCD` ; aucun → pas de comparaison.
- **Session expirée** : l'`ErrorResponse` porte un champ `error` (ex. `EXPIRED_SESSION`, `EXPIRED_AUTHORIZATION_CODE`, `SESSION_DOES_NOT_EXIST`) dont le statut HTTP n'est pas documenté. `EXPIRED_SESSION` et `SESSION_DOES_NOT_EXIST` → `BankAuthExpired` quel que soit le statut ; 401 → `BankAuthExpired` comme avant.
- `psu_type: personal` reste envoyé (la doc recommande de toujours le fournir).

## Critères d'acceptation

- [ ] Banque à `maximum_consent_validity` = 90 jours → `valid_until` envoyé = maintenant + 90 jours ; banque à 180 jours ou plus → 180 jours.
- [ ] Une page avec des transactions `PDNG`, `CNCL` et `BOOK` → seules les `BOOK` sont importées.
- [ ] Transaction sans `entry_reference` ni `transaction_id` → importée avec une référence de repli, et pas de doublon à la synchro suivante.
- [ ] Transaction sans aucune date → ignorée, les autres sont importées.
- [ ] Soldes `CLAV` seul → utilisé pour l'écart de solde ; `INFO` seul → pas de comparaison.
- [ ] Réponse 400 avec `"error": "EXPIRED_SESSION"` → `BankAuthExpired` (état « accès expiré »).

## Baseline

`just test-summary` : All tests passed! (987 tests, après B05)

## Seams

1. **`EnableBankingClient` derrière `MockClient`** (fixtures `test/fixtures/enable_banking/`, ajouter des cas) : `startAuth` reçoit la validité maximale de la banque et plafonne `valid_until` (`Clock` fixe) ; `getTransactions` ignore les statuts autres que `BOOK` et les transactions sans date ; `ErrorResponse` avec `EXPIRED_SESSION` / `SESSION_DOES_NOT_EXIST` → `BankAuthExpired`. Attrape le protocole.
2. **`mapBankTransaction` et le choix du solde** (fonctions publiques de `lib/data/banking/`) : référence de repli stable (même entrée → même référence ; entrées différentes → références différentes), ordre de préférence des types de solde. Attrape les règles pures.
3. **`runSync` / `BankConnection` dans un `ProviderContainer`** (Drift en mémoire, `MockClient`) : deux synchros de suite avec une transaction sans référence → un seul import ; connexion à une banque à 90 jours → `valid_until` de 90 jours demandé. Attrape le branchement de bout en bout.

## Red

- Fichiers de test : `test/application/api_conformity_test.dart` (nouveau), `test/data/banking/banking_mapping_test.dart`, `test/data/banking/enable_banking_client_test.dart`, helper `test/helpers/enable_banking_sync_setup.dart` (`SyncBankServer` : params `transactionsJson`, map `failures`), fixtures `test/fixtures/enable_banking/{transactions_mixed_status,transactions_no_reference,transactions_no_date,balances_clav,balances_info,error_expired_session,error_session_does_not_exist,error_wrong_parameters}.json`
- Signatures attendues : `Aspsp` gagne `Duration maximumConsentValidity` ; `startAuth(..., maximumConsentValidity: Duration)` remplace `validUntil` (le client plafonne à min(180 j, max) depuis son `Clock`) ; `mapBankTransaction` renvoie `BankTransaction?` (null sans date) ; `Money? preferredBankBalance(Iterable<({String type, Money amount})>)` dans `banking_mapping.dart`.
- Tests existants adaptés : `startAuth posts /auth…` (nouveau paramètre, `valid_until` attendu `2027-05-26T10:00:00Z`), `listAspsps…` (assertion de validité max), `banking_mapping_test.dart` (helper `_map` qui applique `!`, à retirer si le warning `unnecessary_non_null_assertion` gêne le lint une fois nullable : c'est le cas voulu).
- Lancer : `timeout 240 flutter test test/data/banking/banking_mapping_test.dart test/data/banking/enable_banking_client_test.dart test/application/api_conformity_test.dart`
- En échec : banking_mapping_test et enable_banking_client_test ne compilent pas (`preferredBankBalance`, `maximumConsentValidity` manquants : tous leurs tests sont rouges) ; api_conformity_test : 6 tests sur 7 échouent à l'exécution :
  - connexion à une banque à 90 jours — `valid_until` envoyé = 180 jours
  - deux synchros sans référence — BankUnavailable (référence manquante)
  - transaction sans date — BankUnavailable fait échouer la synchro
  - seules les BOOK importées par la synchro — PDNG/CNCL importées aussi
  - solde CLAV seul — pas d'écart (type ignoré)
  - 400 EXPIRED_SESSION — BankUnavailable au lieu de BankAuthExpired
  - Garde (passe déjà) : `an INFO balance alone gives no balance gap` et `another 400 error stays BankUnavailable`.

## Green

- Fichiers : lib/data/banking/{enable_banking_client,banking_mapping,enable_banking_source}.dart, lib/application/bank_connection.dart, lib/domain/secret_store.dart
- Changement : `Aspsp` porte `maximumConsentValidity` et `startAuth` plafonne `valid_until` à min(180 j, max) depuis le `Clock` ; transactions non `BOOK` ou sans date ignorées, référence de repli `budget-fallback:<SHA-256>` (pointycastle) ; `preferredBankBalance` (CLBD, ITBD, CLAV, ITAV, XPCD) ; `error` EXPIRED_SESSION / SESSION_DOES_NOT_EXIST → `BankAuthExpired`, ASPSP_RATE_LIMIT_EXCEEDED → `BankRateLimited` (sans test rouge). La validité max est mémorisée (`SecretKeys.bankMaxConsentSeconds`) pour `renew`.
- Suite : 1008 réussis, 0 échoué (baseline 987) ; e2e connect_bank et sync_screen verts ; lint propre.
- Questions ouvertes : ASPSP_RATE_LIMIT_EXCEEDED non couvert par un test (à ajouter) ; `renew` retombe sur 180 j si la validité max n'est pas mémorisée (connexions antérieures).

## Review

- Verdict : fix first
- Must fix :
  - lib/application/bank_connection.dart:~131 — `renew` retombe sur 180 j pour une connexion antérieure (validité max non mémorisée) : une banque à 90 j rejette ou dépasse le plafond, contraire à l'exigence « jamais au-delà de maximum_consent_validity » — relire la validité via `listAspsps` (ou plafonner prudemment) quand la clé manque.
  - test/application/ : aucun test du plafond au renouvellement (clé mémorisée, ni clé absente) — ajouter un test `renew` avec banque à 90 j qui vérifie `valid_until`.
- Consider :
  - test/data/banking/banking_mapping_test.dart:123 — la référence de repli n'est testée que non vide/stable ; rien ne garantit l'absence de collision avec une vraie référence (préfixe `budget-fallback:`) ni la forme — asserter le préfixe.
  - lib/data/banking/banking_mapping.dart:~65 — deux transactions identiques (même compte, jour, montant, libellé) sans référence fusionnent à la déduplication ; limite inhérente, à documenter.
  - lib/data/banking/banking_mapping.dart:34 — un `transaction_amount` absent/mal formé lève une erreur de cast et fait échouer toute la synchro (BankUnavailable), alors que « incomplète jamais bloquante » ; le champ est requis par la doc, donc faible risque.
  - Sécurité : aucun secret ni jeton loggé ; stockage via SecretStore. RAS. Test ASPSP_RATE_LIMIT_EXCEEDED ajouté hors ticket : correct.

## Red (review)

- Fichiers de test : `test/application/api_conformity_test.dart` (groupe `renew`), `test/data/banking/banking_mapping_test.dart` (préfixe `budget-fallback:`)
- Lancer : `timeout 240 flutter test test/application/api_conformity_test.dart test/data/banking/banking_mapping_test.dart`
- En échec : renew avec `bankMaxConsentSeconds` = 90 j — `valid_until` à 180 j ; renew sans la clé — pas de `GET /aspsps`, 180 j ; référence de repli — ne commence pas par `budget-fallback:`

## Review (revérification)

Verdict : ship. `renew` relit `GET /aspsps` quand la validité max n'est pas mémorisée ; tests clé présente et absente.

## Answer

- Consentement : `Aspsp.maximumConsentValidity` ; `startAuth` plafonne `valid_until` à min(180 j, validité max de la banque) depuis le `Clock`. La validité est mémorisée (`SecretKeys.bankMaxConsentSeconds`) ; `renew` la relit via `GET /aspsps` si elle manque (connexions antérieures), repli 180 j si la banque est introuvable.
- Transactions : seules les `BOOK` sont importées ; sans aucune date, la transaction est ignorée ; sans `entry_reference` ni `transaction_id`, référence de repli `budget-fallback:<SHA-256>` sur compte, date, montant et libellé (stable entre exécutions, sans collision avec une vraie référence).
- Soldes : `preferredBankBalance`, ordre `CLBD` › `ITBD` › `CLAV` › `ITAV` › `XPCD` ; aucun → pas de comparaison.
- Erreurs : `error` = `EXPIRED_SESSION` ou `SESSION_DOES_NOT_EXIST` → `BankAuthExpired`, `ASPSP_RATE_LIMIT_EXCEEDED` → `BankRateLimited` (ajouté hors ticket, test par l'orchestrateur), quel que soit le statut HTTP.
- Vérifié : `just test-summary` 1012 verts (baseline 987), `just lint` propre, E2E `connect_bank` et `sync_screen` verts (green). Considers dans `.scratch/FOLLOWUPS.md`.
