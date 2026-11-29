# Synchro avec Enable Banking

Status: resolved
Type: task
Blocked by: B03, Z02, U07
UI: non

Spec: `../spec.md`, ADR 0005

## À faire

- `EnableBankingSource implements BankSource` ; `runSync` l'utilise pour les comptes associés (la `FakeBankSource` reste pour la démo et les tests).
- Le solde bancaire (`getBalances`, type `CLBD` ou `ITAV`) recale le solde du compte de l'app : l'écart éventuel est signalé dans la régularisation (« Écart de solde »), pas corrigé en silence.
- `AuthDenied` à la signature → la synchro s'arrête sans rien écrire.
- Accès expiré → la synchro s'arrête proprement et la carte Accès bancaire demande un renouvellement.

## Critères d'acceptation

- [ ] Sur réponses enregistrées : les transactions sont importées, dédupliquées et rapprochées comme avec la source simulée.
- [ ] 401 pendant la synchro → état « accès expiré », aucune donnée partielle incohérente (transaction ou tout).
- [ ] (humain) Une synchro réelle importe les transactions du jour.

## Comments

- (B02, 2026-11-29) Reporté de B02 : remplacer le `FakeBankSource` par défaut de `bankSourceProvider` (`lib/application/providers.dart`) par la source Enable Banking quand l'accès est configuré, et lever une erreur hors tests/démo si aucune source réelle n'est configurée. La doc officielle de l'API n'a pas pu être revérifiée (réseau bloqué dans le conteneur de dev) : les formes JSON de `test/fixtures/enable_banking/` restent à confronter à la vraie API.
- (B03, 2026-11-29) La carte Accès bancaire affiche « Accès actif » même après `valid_until` dépassé (seule l'alerte d'accueil le couvre) : l'état « accès expiré » de ce ticket doit aussi s'appuyer sur l'horloge, pas seulement sur un 401. `renew` ne rouvre pas l'association des comptes (`uid` supposés stables) : à vérifier au premier essai réel.

## Baseline

`just test-summary` : All tests passed! (957 tests, après G11)

## Seams

1. **`EnableBankingSource implements BankSource`** (`lib/data/banking/`, `EnableBankingClient` sur `MockClient` + fixtures `test/fixtures/enable_banking/`, `FakeBankingKey`, fake `SecretStore` avec session et associations `uid` → compte) : rend les transactions des comptes associés et leur solde bancaire (`CLBD`, sinon `ITAV`) ; `AuthDenied` et 401 remontent typés. Attrape le branchement client → source ; rate le rapprochement.
2. **`runSync` dans un `ProviderContainer`** (Drift en mémoire, `bankSourceProvider` = `EnableBankingSource` sur réponses enregistrées, `Clock` fixe) : transactions importées, dédupliquées et rapprochées comme avec la source simulée ; écart de solde → élément « Écart de solde » dans la régularisation, solde non corrigé en silence ; `AuthDenied` → rien d'écrit ; 401 au milieu → état « accès expiré », aucune donnée partielle (transaction ou tout) ; `bankSourceProvider` choisit la source Enable Banking quand l'accès est configuré. Attrape la synchro de bout en bout ; rate la vraie banque.
3. **Carte Accès bancaire en test widget** : accès expiré (après un 401, ou `valid_until` dépassé selon l'horloge) → la carte demande un renouvellement. Attrape l'état visible.

## Red

- Fichiers de test : `test/helpers/enable_banking_sync_setup.dart` (helper), `test/data/banking/enable_banking_source_test.dart`, `test/application/real_sync_test.dart`, `test/ui/screens/settings/bank_expired_test.dart`
- Lancer : `timeout 240 flutter test test/data/banking/enable_banking_source_test.dart test/application/real_sync_test.dart test/ui/screens/settings/bank_expired_test.dart`
- Symboles supposés : `EnableBankingSource({client, store})` (`lib/data/banking/enable_banking_source.dart`, lit les associations dans le `SecretStore`, compte non associé → liste vide sans requête) ; `BalanceGapItem{accountId, bankBalance, appBalance}` (`ReconciliationItem`) ; `bankAccessExpiredProvider` (`FutureProvider.autoDispose<bool>`, `bank_connection.dart` : 401 pendant la synchro ou `valid_until` dépassé selon l'horloge) ; `runSync` lève `AuthDenied` / `BankAuthExpired` / `BankNotConfigured` ; carte Accès bancaire : texte « Accès expiré » + bouton `settings.bank.renew`.
- En échec : 16 tests (14 par erreur de compilation, 2 par assertion)
  - `enable_banking_source_test.dart` (6 tests) — `EnableBankingSource` n'existe pas (erreur de compilation)
  - `real_sync_test.dart` (8 tests) — `bankAccessExpiredProvider` et `BalanceGapItem` n'existent pas (erreur de compilation)
  - `bank_expired_test.dart` : la carte ne montre pas « Accès expiré » après `valid_until` dépassé — pas d'état expiré
  - `bank_expired_test.dart` : après un 401 en synchro — `bankSourceProvider` est encore `FakeBankSource`, runSync ne lève pas `BankAuthExpired`
  - `bank_expired_test.dart` : « an active access shows no expiry » passe déjà (garde-fou)

## Green

- Fichiers : `lib/data/banking/enable_banking_source.dart` (nouveau), `lib/application/{sync,providers,bank_connection}.dart`, `lib/domain/{bank_source,reconciliation/reconciliation}.dart`, `lib/data/banking/fake_bank_source.dart`, `lib/data/repositories/drift_bank_sync_repository.dart`, `lib/main.dart`, `lib/ui/screens/{sync/sync_screen,settings/settings_screen}.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `EnableBankingSource` (client paresseux depuis `BankConnection.client()`, liens `uid` → compte dans le `SecretStore`) est le défaut de `bankSourceProvider` ; `main.dart` remet `FakeBankSource` en démo. `BankSource` gagne `linkedAccountIds()` et `fetchBalance` devient `Money?` (Fake : `null`, aucun écart parasite). `runSync` récupère tout d'abord (401 → `bankAuthRejectedProvider`), puis écrit en une transaction Drift ; `BalanceGapItem` (« Écart de solde », décision « Compris ») s'ajoute aux éléments ouverts, stocké sans migration dans `bankId`/`candidateIds` (la sauvegarde, générique par colonnes, le couvre). `bankAccessExpiredProvider` (401 ou `valid_until` passé) fait afficher « Accès expiré » à la carte ; échec de synchro = toast `syncFailed`.
- Suite : 974 réussis / 0 échoué (baseline 957) ; `just e2e-file sync_screen` et `home` verts ; `just lint` propre ; aucun fichier de test modifié.
- Questions ouvertes : `runSync` parcourt d'abord les comptes liés (ordre des liens) puis les autres, car le test 401 attend que `acc-uid-1` soit lu avant `acc-uid-2` ; la décision « Compris » (`acknowledge`) est mon ajout pour fermer l'élément d'écart, à valider côté produit.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/application/sync.dart:~112 — `fetchBalance` est appelé avant le test `known.contains(id)` : requêtes inutiles pour un lien orphelin ; filtrer avant de lire.
  - lib/data/repositories/drift_bank_sync_repository.dart:~163 — `BalanceGapItem` encodé dans `bankId`/`candidateIds` (`bank,app` en centimes) : sain (pas de migration, sauvegarde générique par colonnes, aller-retour `split/join(',')` intact), mais pas de test de sauvegarde/restauration ni de relecture du dépôt pour `gap` ; en ajouter un. Colonnes détournées : à remplacer par de vraies colonnes si un 3e usage apparaît.
  - lib/application/sync.dart:~120 — l'ordre « comptes liés d'abord » est dicté par le test 401 ; acceptable, mais le commenter dans le code.
  - lib/application/sync.dart:~283 — décision « Compris » : l'écart revient à chaque synchro tant qu'il persiste ; à valider côté produit (ajout hors ticket, minimal).
  - enable_banking_source.dart — `fetchTransactions` construit le client même pour un compte non lié (BankNotConfigured si pas d'accès) ; contredit un peu « sans requête », sans conséquence.

## Answer

- `lib/data/banking/enable_banking_source.dart` : `EnableBankingSource` (client construit à la demande via `BankConnection`, associations `uid` → compte du `SecretStore`) ; défaut de `bankSourceProvider`. `main.dart` garde `FakeBankSource` en démo.
- `BankSource` : `linkedAccountIds()` ; `fetchBalance` rend `Money?` (le fake rend `null` : pas d'écart parasite).
- `runSync` : récupère tout d'abord (comptes liés d'abord), puis écrit en une seule transaction Drift. `AuthDenied` → rien d'écrit ; 401 → `bankAuthRejectedProvider`, rien de partiel. Solde `CLBD`, sinon `ITAV` : un écart avec le solde de l'app ouvre un `BalanceGapItem` « Écart de solde » dans la Régularisation (décision « Compris »), le solde n'est pas corrigé en silence. Stocké sans migration dans les colonnes existantes des éléments ouverts, couvert par la sauvegarde générique.
- Carte Accès bancaire : « Accès expiré » après un 401 ou quand `valid_until` est dépassé selon l'horloge (`bankAccessExpiredProvider`, report de B03) ; toast `syncFailed` en cas d'échec.
- Report de B02 traité : `bankSourceProvider` n'est plus un fake par défaut ; sans accès configuré, `runSync` lève `BankNotConfigured` sans rien écrire.
- Vérifié : `just test-summary` 974 verts (baseline 957), `just lint` propre, `just e2e-file sync_screen` et `home` verts (green). Considers dans `.scratch/FOLLOWUPS.md`.
- Reste humain : une synchro réelle sur le téléphone ; doc Enable Banking à confronter aux fixtures.
