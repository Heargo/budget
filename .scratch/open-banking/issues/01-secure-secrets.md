# Clé Keystore et configuration de l'accès Enable Banking

Status: ready-for-agent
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
