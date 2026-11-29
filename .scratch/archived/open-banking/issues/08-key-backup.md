# Sauvegarder ou importer la clé privée

Status: resolved
Type: task
Blocked by: B07
UI: oui

Spec: `../../archived/open-banking/spec.md`, ADR 0004 (à réviser)

## Contexte

Demande de l'utilisateur (2026-11-29) : pouvoir sauvegarder la clé privée (la télécharger) et l'importer plutôt que la générer, pour ne pas refaire l'enregistrement Enable Banking à chaque téléphone ou réinstallation. Une clé générée dans l'Android Keystore n'est pas exportable : pour pouvoir la sauvegarder, elle doit être générée hors du Keystore, sauvegardée, puis importée dans le Keystore.

## À faire

- **ADR 0004 révisé** : la clé peut être générée par l'app (logiciel), exportée une fois dans un fichier chiffré par une phrase de passe, puis importée dans le Keystore (`KeyProtection`, `PURPOSE_SIGN`, SHA-256, PKCS1, authentification requise 30 s, biométrie forte ou code) ; elle n'existe en clair qu'en mémoire, le temps de l'export et de l'import. Nouveau risque : quiconque a le fichier et la phrase de passe peut signer.
- **Générer et sauvegarder** (remplace « Générer la clé » de « Configurer ») : paire RSA 2048 générée dans l'app, certificat X.509 auto-signé construit dans l'app, saisie d'une phrase de passe (12 caractères minimum, confirmée), enregistrement du fichier de sauvegarde via `FileGateway.saveFile`, puis import dans le Keystore. Sans sauvegarde enregistrée, rien n'est importé.
- **Importer une clé** : choisir un fichier (`FileGateway.pickFile`) : la sauvegarde de l'app (avec sa phrase de passe), ou une clé privée PEM non chiffrée (PKCS#8 `BEGIN PRIVATE KEY` ou PKCS#1 `BEGIN RSA PRIVATE KEY`, par exemple celle générée dans le navigateur par Enable Banking). Le certificat est repris de la sauvegarde ou reconstruit à partir de la clé.
- **Format de la sauvegarde** : un fichier JSON lisible (`budget-banking-key-<date>.json`) : `format`, `version`, `kdf` (PBKDF2-HMAC-SHA256, sel aléatoire, nombre d'itérations), `cipher` (AES-256-GCM, nonce), texte chiffré contenant la clé PKCS#8 et le certificat. Pas de clé en clair dans le fichier.
- **Kotlin** : nouvelle méthode du canal `importKey(pkcs8, certificate)` (`KeyStore.setEntry` avec `KeyProtection`) ; aucune méthode n'exporte la clé du Keystore.
- La clé, la phrase de passe et la sauvegarde ne passent jamais dans le journal (J01).

## Critères d'acceptation

- [ ] Générer et sauvegarder : le fichier enregistré se déchiffre avec la bonne phrase de passe, et la clé qu'il contient vérifie une signature produite par `sign` après import.
- [ ] Mauvaise phrase de passe → erreur, rien d'importé.
- [ ] Importer une sauvegarde → « Accès configuré » après saisie de l'id d'application ; importer un PEM PKCS#8 ou PKCS#1 → idem.
- [ ] Un fichier qui n'est ni une sauvegarde ni une clé RSA → erreur, rien d'importé.
- [ ] Le fichier de sauvegarde ne contient pas `PRIVATE KEY` en clair.
- [ ] E2E (fakes) : générer et sauvegarder, puis configurer l'accès.
- [ ] (humain) Sur le téléphone : importer la sauvegarde après réinstallation, la synchro fonctionne sans nouvel enregistrement.

## Baseline

`just test-summary` : All tests passed! (1046 tests, après J01)

## Seams

1. **Sauvegarde et import en Dart pur** (`lib/data/banking/` ou `lib/domain/`, fonctions publiques) : génération RSA 2048 + certificat X.509 auto-signé (vérifié avec `openssl`), chiffrement/déchiffrement de la sauvegarde (aller-retour, mauvaise phrase de passe → erreur typée, fichier sans `PRIVATE KEY` en clair), lecture des PEM PKCS#8 et PKCS#1, fichier invalide → erreur typée. Attrape la crypto et le format.
2. **`BankingKey` étendue** (`importKey`) avec le fake (`FakeBankingKey` importe la clé et signe avec) : après import, `sign` produit une signature vérifiable par le certificat ; `generate` sans sauvegarde n'importe rien. Attrape le contrat du canal ; rate le Keystore réel (critère humain).
3. **Feuille « Configurer » en test widget** (`pumpApp`, `FakeFileGateway`, `FakeBankingKey`) : « Générer et sauvegarder » (phrase de passe, fichier enregistré, puis id d'application → « Accès configuré ») ; « Importer une clé » (sauvegarde + phrase de passe, PEM non chiffré, mauvaise phrase de passe, fichier invalide). Plus l'E2E du ticket.

## Red

- Fichiers de test : `test/data/banking/key_backup_test.dart`, `test/data/secure/fake_banking_key_import_test.dart`, `test/ui/screens/settings/bank_key_backup_test.dart`, `integration_test/key_backup_test.dart` ; fixtures et helpers : `test/fixtures/keys/key_variants.dart` (clé de test en PKCS#1, clé EC), `test/fixtures/keys/other_test_key.dart` (seconde clé RSA + certificat), `test/helpers/openssl.dart`, `test/helpers/key_backup_setup.dart`.
- Lancer : `timeout 240 flutter test test/data/banking/key_backup_test.dart test/data/secure/fake_banking_key_import_test.dart test/ui/screens/settings/bank_key_backup_test.dart` puis `just e2e-file key_backup`
- API publique attendue :
  - `lib/domain/budget_error.dart` : `final class WrongPassphrase extends BudgetError`, `final class InvalidKeyFile extends BudgetError`.
  - `lib/data/banking/key_backup.dart` (Dart pur + pointycastle) : `defaultKeyBackupIterations` (>= 600000) ; `class BankingKeyMaterial({Uint8List pkcs8, String certificatePem})` ; `Future<BankingKeyMaterial> generateBankingKeyMaterial()` (RSA 2048 + X.509 auto-signé) ; `Future<Uint8List> encryptKeyBackup(BankingKeyMaterial, String passphrase, {int iterations = defaultKeyBackupIterations})` ; `Future<BankingKeyMaterial> decryptKeyBackup(List<int> bytes, String passphrase)` (`WrongPassphrase` si la phrase est fausse, `InvalidKeyFile` si ce n'est pas une sauvegarde) ; `String keyBackupFileName(DateTime)` = `budget-banking-key-2026-11-27.json` ; `enum KeyFileKind { backup, pem, invalid }` + `KeyFileKind detectKeyFile(List<int>)` ; `BankingKeyMaterial readPrivateKeyPem(String)` (PKCS#8 et PKCS#1, certificat reconstruit, `InvalidKeyFile` sinon).
  - Format du JSON : `format: "budget-banking-key"`, `version: 1`, `kdf: {name: "PBKDF2-HMAC-SHA256", salt (base64, 16 o), iterations}`, `cipher: {name: "AES-256-GCM", nonce (base64, 12 o)}`, `ciphertext` (base64, tag GCM 128 bits en suffixe) ; clair déchiffré = JSON `{"pkcs8": base64, "certificate": PEM}` ; clé AES = PBKDF2(phrase UTF-8, sel, itérations, 32 o).
  - `BankingKey.importKey(List<int> pkcs8, String certificatePem)` (+ `FakeBankingKey.importKey` : `exists()` devient vrai, `certificatePem()` et `sign` utilisent la clé importée, `generateCount` inchangé).
  - `lib/application/providers.dart` : `keyBackupIterationsProvider` (`Provider<int>`, défaut `defaultKeyBackupIterations`) et `keyMaterialGeneratorProvider` (`Provider<Future<BankingKeyMaterial> Function()>`, défaut `generateBankingKeyMaterial`) ; les tests les surchargent (1000 itérations, clé de test).
  - Feuille « Configurer » (clés) : `bank.generate` ouvre la saisie de phrase (« Générer et sauvegarder ») avec `bank.passphrase`, `bank.passphrase.confirm`, `bank.passphrase.submit`, erreur `bank.passphrase.error` (moins de 12 caractères ou confirmation différente : rien enregistré, rien importé) ; enregistrement via `fileGatewayProvider.saveFile` (nom du fichier, `application/json`) puis `importKey` seulement si l'enregistrement est confirmé ; ensuite `bank.share` puis `bank.appId`/`bank.save` comme avant. `bank.import` : `pickFile(extensions)` avec au moins `json` et `pem` ; sauvegarde → même saisie `bank.passphrase` (un seul champ) + `bank.passphrase.submit` ; PEM → pas de phrase ; erreur (mauvaise phrase, fichier invalide) = `bank.import.error`, rien d'importé ; après un import réussi, le champ `bank.appId` est actif sans étape de partage (certificat déjà enregistré). Le travail PBKDF2/RSA peut passer par un isolat : les tests laissent le temps réel s'écouler (`runAsync`).
  - Les tests existants de `bank_access_test` (widget et E2E) qui appuient directement sur `bank.generate` sans phrase de passe sont à adapter au green.
- En échec : 41 tests environ, tous par symbole manquant (`key_backup.dart`, `importKey`, `keyBackupIterationsProvider`, `keyMaterialGeneratorProvider`, `WrongPassphrase`, `InvalidKeyFile`) tant que le green n'existe pas : 
  - `key_backup_test.dart` — génération, aller-retour, mauvaise phrase, format JSON, pas de `PRIVATE KEY` en clair, sel/nonce aléatoires, déchiffrement indépendant, texte chiffré altéré, itérations de prod, nom de fichier, `detectKeyFile`, lecture PKCS#8/PKCS#1, certificat reconstruit, refus EC/certificat/texte, sauvegarde invalide : API absente.
  - `fake_banking_key_import_test.dart` — 3 tests : `importKey` absent.
  - `bank_key_backup_test.dart` — générer et sauvegarder (fichier déchiffrable, clé importée qui signe, partage + id → « Accès configuré », 12 caractères acceptés, 11 refusés, confirmation différente, enregistrement annulé), importer (sauvegarde, mauvaise phrase, PEM PKCS#8, PEM PKCS#1, fichier texte, clé EC, JSON étranger, sélecteur annulé) : symboles et clés `bank.passphrase*`, `bank.import*` absents.
  - `integration_test/key_backup_test.dart` — générer et sauvegarder puis configurer l'accès : symboles absents.
- Tests existants adaptés au nouveau flux (phrase de passe, `FakeFileGateway`, `keyBackupOverrides()`), intention gardée : `test/ui/screens/settings/bank_access_test.dart` (les 4 tests ; ceux qui passent par `bank.generate` échouent tant que le green manque), `integration_test/bank_access_test.dart`. Le test « Régénérer la clé » (`generateCount`) est inchangé : le green décide du sort de `generate()`.

## Green

- Fichiers : `lib/data/banking/key_backup.dart`, `lib/domain/budget_error.dart`, `lib/domain/banking_key.dart`, `lib/data/secure/android_banking_key.dart`, `lib/data/secure/fake_banking_key.dart`, `android/app/src/main/kotlin/dev/budget/budget/BankingKeyChannel.kt`, `lib/application/providers.dart`, `lib/application/bank_access.dart`, `lib/ui/screens/settings/bank_access_sheet.dart`, `lib/l10n/*.arb`, `docs/adr/0004-secrets-enable-banking.md`, `test/helpers/failing_banking_key.dart` (une méthode ajoutée)
- Changement : `key_backup.dart` (Dart pur + pointycastle : génération RSA 2048 et certificat X.509 en isolat, sauvegarde JSON PBKDF2/AES-GCM en isolat, lecture PEM PKCS#8/PKCS#1) ; `BankingKey.importKey` (Android : canal Kotlin `KeyProtection`, fake) ; feuille « Configurer » avec « Générer et sauvegarder » / « Importer une clé » et saisie de phrase ; octets de clé effacés après usage ; ADR 0004 révisé.
- Suite : 1080 réussis, 0 échoué (baseline 1046 + les nouveaux tests) ; E2E `key_backup` et `bank_access` verts ; lint propre.
- Questions ouvertes : `test/helpers/failing_banking_key.dart` (helper non rouge) implémente `BankingKey` : une méthode `importKey` vide ajoutée pour qu'il compile, il reste donc modifié et non indexé ; le certificat généré a une validité fixe 2020-2120 (pas d'horloge en couche data) ; la clé Kotlin n'est pas testée ici (critère humain).

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/data/banking/key_backup.dart:247 — bornes d'itérations 1..10 000 000 : borne basse trop permissive (un fichier forgé à 1 itération est accepté) et aucun test des bornes ; relever le plancher (ex. 100 000) et tester 0 / 10^12.
  - lib/data/banking/key_backup.dart:217 — `_decrypt` n'attrape que `InvalidCipherTextException` ; un ciphertext tronqué (< 16 octets) doit être testé pour confirmer qu'il ne sort pas en erreur non typée depuis l'isolat.
  - lib/data/banking/key_backup.dart:264 — le certificat d'une sauvegarde n'est pas vérifié contre la clé ; Keystore.setEntry échouerait avec une erreur brute (`keystore_error`).
  - android/.../BankingKeyChannel.kt:151 — `deleteEntry` avant `setEntry` : si l'import échoue, l'ancienne clé est perdue ; setEntry remplace déjà l'alias.
  - lib/ui/screens/settings/bank_access_sheet.dart:_submitCreate — une exception non `BudgetError` (saveFile, génération) remonte non gérée ; pas de message.
  - lib/data/secure/android_banking_key.dart:41 — la copie `Uint8List.fromList` n'est pas effacée côté Dart.

## Red (review)

- Fichiers : `test/data/banking/key_backup_test.dart` (groupe « hostile files »), `test/data/secure/fake_banking_key_import_test.dart`, `test/ui/screens/settings/bank_key_backup_test.dart`, helper `test/helpers/fake_file_gateway.dart` (`saveError`).
- Lancer : `timeout 240 flutter test <fichier>` pour chacun des trois.
- Symboles attendus : `FakeBankingKey.failImport` (bool ; `importKey` lève sans toucher à l'ancienne clé) ; clé `bank.generate.error` (erreur affichée quand `saveFile` lève autre chose qu'un `BudgetError`).
- En échec : itérations 0 / 1 / 99 999 / 10^12 → `InvalidKeyFile` (plancher 100 000, plafond 10 000 000) ; texte chiffré tronqué et base64 invalide (texte, sel, nonce) → `InvalidKeyFile` ou `WrongPassphrase` seulement ; certificat ne correspondant pas à la clé → `InvalidKeyFile` ; `saveFile` qui lève `StateError` → erreur affichée, rien d'importé ; `importKey` en échec → ancienne clé utilisable.
- Attention green : les tests existants chiffrent avec 1000 itérations et déchiffrent avec `decryptKeyBackup(bytes, phrase)` ; avec un plancher de 100 000 ils échoueraient. Le green doit donc rendre le plancher paramétrable (ex. `decryptKeyBackup(..., {int minIterations})`, alimenté en test via `keyBackupIterationsProvider`) ou je dois adapter ces tests.
- Plancher : `decryptKeyBackup(bytes, phrase, {int minIterations = 100000})` ; `keyBackupMinIterationsProvider` (`Provider<int>`, 100 000 en prod), surchargé à 1000 par `keyBackupOverrides()`. Les tests à 1000 itérations passent `minIterations: 1000` ; le groupe « hostile files » garde le plancher par défaut.

## Review (revérification)

Verdict : ship. Plancher et plafond d'itérations, fichiers tronqués, certificat ≠ clé, erreurs non typées de la feuille, ancienne clé gardée si l'import échoue : corrigés et testés. Copie de la clé effacée après l'appel au canal (orchestrateur).

## Answer

- `lib/data/banking/key_backup.dart` (Dart pur, pointycastle, calculs lourds dans un isolat) : paire RSA 2048 (exposant 65537, aléa `FortunaRandom` amorcé par `Random.secure`) et certificat X.509 auto-signé SHA256withRSA ; sauvegarde JSON `budget-banking-key` v1 : PBKDF2-HMAC-SHA256 (600 000 itérations, sel 16 octets), AES-256-GCM (nonce 12 octets, tag 128 bits), clair = PKCS#8 + certificat ; lecture des PEM PKCS#8 et PKCS#1 avec certificat reconstruit. Fichiers hostiles refusés : itérations hors [100 000, 10 000 000], base64 ou texte tronqué, certificat qui ne correspond pas à la clé → `InvalidKeyFile` ; mauvaise phrase de passe → `WrongPassphrase`.
- `BankingKey.importKey` : Kotlin `KeyStore.setEntry` avec `KeyProtection` (signature, SHA-256, PKCS1, authentification 30 s, biométrie forte ou code), sans `deleteEntry` préalable : un import raté garde l'ancienne clé. Aucune méthode n'exporte la clé du Keystore. Octets en clair effacés après usage (Dart et Kotlin).
- Feuille « Configurer » : « Générer et sauvegarder » (phrase de passe de 12 caractères minimum, confirmée ; import seulement après l'enregistrement confirmé du fichier) et « Importer une clé » (sauvegarde avec sa phrase de passe, ou PEM non chiffré). Toute erreur → message, rien d'importé. « Régénérer la clé » garde la génération dans le Keystore.
- ADR 0004 révisé (2026-11-29) : génération logicielle, export chiffré, import Keystore, nouveau risque.
- Rien dans le journal (J01) : ni clé, ni phrase de passe, ni sauvegarde.
- Vérifié : `just test-summary` 1089 verts (baseline 1046), `just lint` propre, E2E `key_backup` et `bank_access` verts. Kotlin non compilé ici.
- Reste humain : sur le téléphone, importer la sauvegarde après réinstallation, la synchro marche sans nouvel enregistrement.
