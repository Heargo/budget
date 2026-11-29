# 0004 Secrets Enable Banking

Status: accepted (2026-11-27, révisé le 2026-11-27 et le 2026-11-29)

Enable Banking authentifie l'app par un JWT signé RS256 avec la **clé privée de l'application** (`kid` = id d'application). Enable Banking accepte un certificat fourni par l'utilisateur à l'enregistrement de l'application ; la clé privée n'a donc pas à venir de chez eux.

Décision :

- La paire RSA 2048 est **générée sur le téléphone, dans l'Android Keystore**, non exportable. La clé privée n'existe sous aucune autre forme : ni fichier `.pem`, ni presse-papiers, ni APK, ni mémoire de l'app. Le Keystore signe lui-même (`SHA256withRSA`).
- La clé est **liée à l'authentification de l'utilisateur** : empreinte ou code du téléphone (`setUserAuthenticationParameters`, `AUTH_BIOMETRIC_STRONG | AUTH_DEVICE_CREDENTIAL`, validité courte, quelques dizaines de secondes). Sans authentification, le Keystore refuse de signer ; c'est une garantie matérielle, pas un contrôle dans l'app. Conséquence : pas de synchro en arrière-plan (ADR 0005). `minSdk` 30.
- Parcours, dans Réglages › Accès bancaire › « Configurer » : l'app génère la paire, exporte le **certificat auto-signé** (partage Android ; il est public, n'importe quel canal convient), l'utilisateur enregistre l'application dans le control panel d'Enable Banking avec ce certificat, puis saisit l'**id d'application** retourné.
- Régénérer la clé (nouvel enregistrement à faire chez Enable Banking) : à la demande, après réinstallation ou changement de téléphone, et quand le Keystore invalide la clé (nouvelle empreinte enrôlée, verrouillage de l'écran retiré).
- L'id d'application, les ids de session et les `uid` de comptes ne permettent pas de signer : ils sont dans `flutter_secure_storage` (chiffrés par une clé Keystore), sans authentification à la lecture.
- Plus d'injection au build : aucun secret dans le binaire, pas de `secrets.json`. Le `.gitignore` garde `secrets.json`, `*.pem` et `.env` par précaution.
- Le JWT est signé à la demande, à durée courte (1 h) ; il n'est jamais écrit sur disque ni loggé.

## Révision du 2026-11-29 : sauvegarde et import de la clé

Une clé générée dans le Keystore n'est pas exportable : elle est perdue à chaque réinstallation ou changement de téléphone, et il faut refaire l'enregistrement chez Enable Banking. Pour pouvoir la sauvegarder, la clé est désormais **générée par l'app (logiciel), exportée une fois dans un fichier chiffré, puis importée dans le Keystore**. Ce qui précède reste vrai pour tout ce qui suit l'import.

- **Génération** : paire RSA 2048 et certificat X.509 auto-signé construits en Dart (`lib/data/banking/key_backup.dart`, pointycastle), dans un isolat. La clé n'existe en clair qu'en mémoire, le temps de l'export et de l'import ; les octets sont écrasés ensuite quand c'est possible (Dart ne garantit pas l'absence de copies).
- **Export** : un fichier JSON `budget-banking-key-<date>.json`, clé PKCS#8 et certificat chiffrés en AES-256-GCM avec une clé dérivée de la phrase de passe par PBKDF2-HMAC-SHA256 (sel aléatoire de 16 octets, 600 000 itérations ou plus). Phrase de passe de 12 caractères minimum, confirmée. Le fichier ne contient aucune clé en clair ; la phrase de passe n'est ni stockée ni journalisée.
- **Import dans le Keystore** : `KeyStore.setEntry` avec `KeyProtection` (`PURPOSE_SIGN`, SHA-256, PKCS#1, authentification requise, 30 s, biométrie forte ou code). Une fois importée, la clé est utilisée comme avant, par `BankingKey.sign` seulement ; aucune méthode du canal ne l'exporte du Keystore. Sans sauvegarde enregistrée, rien n'est importé.
- **Import d'une clé existante** : la sauvegarde de l'app (avec sa phrase de passe) ou une clé PEM non chiffrée (PKCS#8 ou PKCS#1, par exemple celle générée par Enable Banking). Le certificat est repris de la sauvegarde ou reconstruit. Un autre fichier est refusé et rien n'est importé.
- **Nouveau risque** : quiconque a le fichier de sauvegarde et la phrase de passe peut signer des requêtes à notre place. Le fichier doit être rangé à part (gestionnaire de mots de passe, cloud personnel chiffré) et la phrase de passe longue. Le Keystore n'offre plus de protection avant l'import : pendant l'export et l'import, la clé est dans la mémoire de l'app, donc exposée à un téléphone compromis. La protection matérielle (non exportable, authentification) reste acquise après l'import.
- **Génération dans le Keystore** (`generate`) : conservée pour « Régénérer la clé » ; cette clé n'est pas sauvegardable.
- La clé, la phrase de passe et la sauvegarde ne passent jamais dans le journal.
