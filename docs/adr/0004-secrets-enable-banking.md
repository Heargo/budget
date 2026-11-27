# 0004 Secrets Enable Banking

Status: accepted (2026-11-27)

Enable Banking authentifie l'app par un JWT signé RS256 avec la **clé privée de l'application** (`kid` = id d'application). L'utilisateur build l'app pour lui-même avec ses propres secrets.

Décision :

- Les secrets ne sont **jamais dans git** (`.gitignore` : `secrets.json`, `*.pem`, `.env`).
- Deux façons de les fournir, même stockage ensuite :
  1. **Import au premier lancement** (recommandé) : l'utilisateur choisit son fichier `.pem` et saisit l'id d'application ; rien n'est dans l'APK.
  2. **Injection au build** (`--dart-define-from-file=secrets.json`), comme demandé : pratique, mais une valeur compilée dans un APK peut être extraite par quiconque obtient l'APK (même avec `--obfuscate`). Au premier lancement, la valeur est déplacée dans le stockage sécurisé ; elle reste néanmoins dans le binaire. L'APK ne doit donc jamais être partagé.
- Stockage : `flutter_secure_storage` (chiffrement par une clé **Android Keystore** non exportable) ; lecture de la clé privée derrière une authentification **biométrique** (`local_auth`) quand le verrouillage est activé.
- Le JWT est signé sur l'appareil, à durée courte (1 h) ; il n'est jamais écrit sur disque ni loggé.
