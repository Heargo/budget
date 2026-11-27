# 0004 Secrets Enable Banking

Status: accepted (2026-11-27, révisé le 2026-11-27)

Enable Banking authentifie l'app par un JWT signé RS256 avec la **clé privée de l'application** (`kid` = id d'application). Enable Banking accepte un certificat fourni par l'utilisateur à l'enregistrement de l'application ; la clé privée n'a donc pas à venir de chez eux.

Décision :

- La paire RSA 2048 est **générée sur le téléphone, dans l'Android Keystore**, non exportable. La clé privée n'existe sous aucune autre forme : ni fichier `.pem`, ni presse-papiers, ni APK, ni mémoire de l'app. Le Keystore signe lui-même (`SHA256withRSA`).
- La clé est **liée à l'authentification de l'utilisateur** : empreinte ou code du téléphone (`setUserAuthenticationParameters`, `AUTH_BIOMETRIC_STRONG | AUTH_DEVICE_CREDENTIAL`, validité courte, quelques dizaines de secondes). Sans authentification, le Keystore refuse de signer ; c'est une garantie matérielle, pas un contrôle dans l'app. Conséquence : pas de synchro en arrière-plan (ADR 0005). `minSdk` 30.
- Parcours, dans Réglages › Accès bancaire › « Configurer » : l'app génère la paire, exporte le **certificat auto-signé** (partage Android ; il est public, n'importe quel canal convient), l'utilisateur enregistre l'application dans le control panel d'Enable Banking avec ce certificat, puis saisit l'**id d'application** retourné.
- Régénérer la clé (nouvel enregistrement à faire chez Enable Banking) : à la demande, après réinstallation ou changement de téléphone, et quand le Keystore invalide la clé (nouvelle empreinte enrôlée, verrouillage de l'écran retiré).
- L'id d'application, les ids de session et les `uid` de comptes ne permettent pas de signer : ils sont dans `flutter_secure_storage` (chiffrés par une clé Keystore), sans authentification à la lecture.
- Plus d'injection au build : aucun secret dans le binaire, pas de `secrets.json`. Le `.gitignore` garde `secrets.json`, `*.pem` et `.env` par précaution.
- Le JWT est signé à la demande, à durée courte (1 h) ; il n'est jamais écrit sur disque ni loggé.
