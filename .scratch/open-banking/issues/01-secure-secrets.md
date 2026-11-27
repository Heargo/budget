# Stockage sécurisé des secrets Enable Banking

Status: ready-for-agent
Type: task
Blocked by: X01, R01
UI: oui

Spec: `../spec.md`, ADR 0004

## À faire

- Interface `SecretStore` (`read`, `write`, `delete`, `hasSecrets`), implémentation `flutter_secure_storage` (`encryptedSharedPreferences`, Keystore), fake en mémoire pour les tests.
- `BiometricGate` (`local_auth`) : si le verrouillage biométrique est activé (R01), la lecture de la clé privée demande une authentification ; fake pour les tests.
- Réglages › Accès bancaire › « Configurer » : saisir l'id d'application, choisir le fichier `.pem` (`file_picker`) ; validation (PEM RSA lisible) ; le fichier source n'est pas copié ailleurs.
- Injection au build : si `--dart-define=EB_APP_ID=…` et `EB_PRIVATE_KEY=…` (via `--dart-define-from-file=secrets.json`) sont présents et que le stockage est vide, ils y sont copiés au premier lancement. `secrets.example.json` documente le format.

## Critères d'acceptation

- [ ] Import d'un PEM de test (généré dans `test/fixtures/keys/`, clé de test sans valeur) → `hasSecrets` vrai ; PEM invalide → message d'erreur, rien n'est écrit.
- [ ] Verrouillage activé et biométrie refusée → la lecture échoue avec `BiometricDenied`.
- [ ] Valeurs de build présentes et stockage vide → copiées une fois.
- [ ] `git grep -I "BEGIN PRIVATE KEY"` ne trouve que la clé de test.
- [ ] E2E : configurer l'accès avec la clé de test (fakes) → la carte affiche « Accès configuré ».
