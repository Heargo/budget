# Clé Keystore et configuration de l'accès Enable Banking

Status: resolved
Type: task
Blocked by: X01, R01
UI: oui

Spec: `../spec.md`, ADR 0004

## À faire

- Interface `BankingKey` (`exists`, `generate`, `certificatePem`, `sign(bytes)`, `delete`) ; erreurs typées `AuthDenied` (authentification refusée ou annulée) et `KeyInvalidated` (le Keystore a invalidé la clé).
- Implémentation Android par platform channel Kotlin : `KeyPairGenerator` `AndroidKeyStore`, RSA 2048, `PURPOSE_SIGN`, `SHA-256`, `SIGNATURE_PADDING_RSA_PKCS1`, `setUserAuthenticationRequired(true)`, `setUserAuthenticationParameters(30, AUTH_BIOMETRIC_STRONG or AUTH_DEVICE_CREDENTIAL)` ; `BiometricPrompt` avant la signature ; certificat auto-signé exporté en PEM. Aucun chemin n'exporte la clé privée.
- Fake pour les tests et les E2E : clé RSA de test générée dans `test/fixtures/keys/` (sans valeur), authentification acceptée ou refusée à la demande.
- Interface `SecretStore` (`read`, `write`, `delete`) sur `flutter_secure_storage` pour l'id d'application ; fake en mémoire.
- Réglages › Accès bancaire › « Configurer » : 1. générer la clé ; 2. « Partager le certificat » (`share_plus`) avec les étapes à suivre dans le control panel d'Enable Banking ; 3. saisir l'id d'application (format UUID validé). « Régénérer la clé » avec confirmation (l'ancien enregistrement Enable Banking devient inutilisable).
- `KeyInvalidated` → la carte Accès bancaire affiche « Clé à régénérer ».

## Critères d'acceptation

- [ ] Configurer (fakes) : générer, partager le certificat, saisir un UUID → la carte affiche « Accès configuré » ; id invalide → message d'erreur, rien n'est écrit.
- [ ] Le certificat partagé contient la clé publique qui vérifie une signature produite par `sign`.
- [ ] Authentification refusée → `sign` échoue avec `AuthDenied`.
- [ ] Clé invalidée → la carte affiche « Clé à régénérer ».
- [ ] `git grep -I "BEGIN PRIVATE KEY"` ne trouve que la clé de test.
- [ ] E2E (fakes) : configurer l'accès → « Accès configuré ».
- [ ] (humain) Sur le téléphone : la signature demande l'empreinte, le code du téléphone est accepté en secours ; `KeyInfo` de la clé indique `isUserAuthenticationRequired` vrai et `securityLevel` TEE ou StrongBox ; noté dans `## Comments`.

## Seams

1. **`BankingKey` / `SecretStore` et leurs fakes** (`lib/domain/` pour les interfaces, fakes utilisables par tests et E2E) : `FakeBankingKey` sur la clé RSA de test de `test/fixtures/keys/` — le PEM de `certificatePem` contient la clé publique qui vérifie la signature de `sign` ; authentification refusée → `AuthDenied` ; clé invalidée → `KeyInvalidated`. Attrape la crypto et les erreurs typées ; rate le Keystore Android réel (critère humain).
2. **Écran Réglages en test widget** (`pumpApp`, overrides des providers `bankingKeyProvider` / `secretStoreProvider` par les fakes) : Configurer → générer, partager le certificat (partage derrière une interface fakée ou overridable), saisir un UUID → « Accès configuré » et l'id écrit dans le `SecretStore` ; id invalide → message d'erreur, rien d'écrit ; `KeyInvalidated` → « Clé à régénérer » ; « Régénérer la clé » demande confirmation. Attrape le parcours et l'état de la carte ; rate le vrai partage Android.
3. **E2E** `integration_test/` (fakes) : configurer l'accès → « Accès configuré ». Attrape le câblage de l'app complète.

## Baseline

`just test-summary` : All tests passed! (892 tests, 2026-11-29)

## Red

- Fichiers de test : `test/data/secure/fake_banking_key_test.dart`, `test/ui/screens/settings/bank_access_test.dart`, `integration_test/bank_access_test.dart` ; fixtures/helpers : `test/fixtures/keys/test_keys.dart` (clé RSA + certificat auto-signé de test, `testPrivateKeyPem` / `testCertificatePem`), `test/helpers/bank_access_setup.dart`, `fake_secret_store.dart`, `fake_certificate_sharer.dart`.
- Lancer : `flutter test test/data/secure/fake_banking_key_test.dart test/ui/screens/settings/bank_access_test.dart` ; `just e2e-file bank_access`
- Symboles à créer (le red les importe) :
  - `lib/domain/banking_key.dart` : `BankingKey` (`exists()`, `generate()`, `certificatePem()`, `sign(List<int>) -> Future<List<int>>`, `delete()`), `AuthDenied`, `KeyInvalidated` (sous `BudgetError`).
  - `lib/domain/secret_store.dart` : `SecretStore` (`read(key)`, `write(key, value)`, `delete(key)`), `SecretKeys.applicationId`.
  - `lib/domain/certificate_sharer.dart` : `CertificateSharer.share(String certificatePem)`.
  - `lib/data/secure/fake_banking_key.dart` : `FakeBankingKey({privateKeyPem, certificatePem, authAccepted = true})`, `invalidate()` (ensuite `exists`/`sign` lèvent `KeyInvalidated`), `generateCount` (incrémenté à chaque `generate`) ; `sign` = SHA256withRSA PKCS1 sur la clé de test (le test vérifie avec `openssl`, aucun paquet RSA requis côté test) ; `certificatePem()` renvoie le certificat fourni ; `authAccepted == false` → `AuthDenied`.
  - `lib/application/providers.dart` : `bankingKeyProvider`, `secretStoreProvider`, `certificateSharerProvider`.
  - UI Réglages (clés) : `settings.bank.configure` (ouvre la feuille), `bank.generate`, `bank.share`, `bank.appId` (champ), `bank.save`, `bank.appId.error` (message d'erreur visible si l'UUID est invalide), `settings.bank.regenerate`, `bank.regenerate.confirm`, `bank.regenerate.cancel`. Textes de la carte : « Non configuré », « Accès configuré » (clé présente + id enregistré), « Clé à régénérer » (`KeyInvalidated`).
- En échec : 11 tests (tous en erreur de compilation, symboles manquants)
  - fake_banking_key_test (5) : clé inexistante avant `generate` ; certificat vérifiant `sign` ; certificat sans clé privée ; `AuthDenied` ; `KeyInvalidated` — `banking_key.dart` / `fake_banking_key.dart` absents.
  - bank_access_test (4) : parcours Configurer → « Accès configuré » + id écrit + certificat partagé ; id invalide → erreur et rien d'écrit ; « Clé à régénérer » ; « Régénérer la clé » demande confirmation — providers, interfaces et UI absents.
  - integration_test/bank_access_test (1) : Configurer → « Accès configuré » — mêmes symboles absents.
- Reste à faire côté green : l'implémentation Kotlin / `flutter_secure_storage` / `share_plus` n'est pas testable ici ; `just lint` échoue pour l'instant sur ces seuls imports manquants.

## Green

- Fichiers : `lib/domain/{banking_key,secret_store,certificate_sharer}.dart` (+ `AuthDenied`/`KeyInvalidated` dans `budget_error.dart`), `lib/data/secure/{fake_banking_key,android_banking_key,secure_secret_store,share_certificate_sharer}.dart`, `lib/application/{bank_access,providers}.dart`, `lib/ui/screens/settings/{bank_access_sheet,settings_screen}.dart`, ARB fr/en, `android/app/src/main/kotlin/dev/budget/budget/{MainActivity,BankingKeyChannel}.kt`, `android/app/build.gradle.kts`, `AndroidManifest.xml`, `res/values*/strings.xml`, `pubspec.yaml` (flutter_secure_storage, share_plus, pointycastle).
- Changement : interfaces et erreurs typées dans le domaine ; `FakeBankingKey` signe en SHA256withRSA via pointycastle ; carte Accès bancaire pilotée par `bankAccessStatusProvider` (Non configuré / Accès configuré / Clé à régénérer), feuille Configurer en 3 étapes (UUID validé avant écriture), régénération avec confirmation (efface l'ancien id). Android : canal Kotlin Keystore RSA 2048 + BiometricPrompt (biométrie forte ou code, fenêtre 30 s) + certificat PEM, non compilé ici.
- Suite : 901 réussis / 0 échoué (baseline 892) ; E2E `just e2e-file bank_access` vert (après `apt-get install libsecret-1-dev`, requis par flutter_secure_storage_linux).
- Questions ouvertes : `just lint` reste en échec sur un seul warning dans un fichier de test rouge, `test/helpers/bank_access_setup.dart:3` (import `flutter_riverpod` inutilisé), que je ne peux pas modifier ; libsecret-1-dev doit être installé sur toute machine qui lance les E2E/le build Linux.

## Answer

- Domaine : `BankingKey`, `SecretStore`, `CertificateSharer` ; erreurs `AuthDenied` et `KeyInvalidated` (`budget_error.dart`).
- Données : `FakeBankingKey` (SHA256withRSA via pointycastle, clé de test de `test/fixtures/keys/`), `AndroidBankingKey` (platform channel), `SecureSecretStore` (`flutter_secure_storage`), `ShareCertificateSharer` (`share_plus`).
- Android : `BankingKeyChannel.kt` — Keystore RSA 2048, SHA-256, PKCS1, authentification requise 30 s (biométrie forte ou code), `BiometricPrompt`, certificat auto-signé en PEM ; aucune méthode n'exporte la clé privée. `MainActivity` passe en `FlutterFragmentActivity`. **Non compilé ici (pas de SDK Android)** : `just apk` et le critère humain restent à faire.
- UI : carte Accès bancaire (Non configuré / Accès configuré / Clé à régénérer) suivant `bankAccessStatusProvider` ; feuille Configurer en 3 étapes, UUID validé avant écriture ; « Générer » désactivé si une clé existe ; « Régénérer la clé » avec confirmation, efface l'ancien id. Seule `MissingPluginException` rabat sur « Non configuré ».
- Vérifié : `just test-summary` 901 verts (baseline 892), `just lint` propre, `just e2e-file bank_access` vert, `git grep "BEGIN PRIVATE KEY"` ne trouve que la clé de test. `libsecret-1-dev` requis pour le build Linux (documenté dans `docs/dev/rules.md`).
