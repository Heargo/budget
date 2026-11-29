# Sauvegarder ou importer la clé privée

Status: ready-for-agent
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
