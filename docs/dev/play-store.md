# Fiche et formulaires du Play Store

Réponses préparées le 2026-12-27, à relire par l'utilisateur au moment de remplir la Play Console : les formulaires changent, et c'est lui qui les signe. Les règles de Google relevées ce jour-là sont dans le ticket O05 (`.scratch/archived/release/issues/`).

## Fiche

| Élément | Fichier |
| --- | --- |
| Titre, descriptions | `store/<langue>/*.txt` |
| Captures | `store/<langue>/*.png`, refaites par `just store-shots` |
| Icône, image de présentation | `store/images/icon.png`, `feature.png` (source `feature.svg`) |

- Catégorie : Finance. Site et confidentialité : `https://heargo.github.io/budget/privacy/`.
- Google demande une **adresse de contact**, montrée publiquement : à choisir par l'utilisateur.
- Ne pas annoncer de verrouillage par empreinte : le réglage existe, mais n'a aucun effet aujourd'hui. À construire ou à retirer avant une diffusion publique.
- Seules les banques françaises sont proposées (`bankCountry`), et les montants sont en euros : la fiche le dit.

## Sécurité des données

Non exigé tant que l'app n'est que sur la piste de test interne ; obligatoire pour toute autre piste.

Google appelle « collecte » l'envoi de données hors de l'appareil, y compris par une bibliothèque.

| Ce qui sort | Vers | Preuve | Réponse proposée |
| --- | --- | --- | --- |
| Demandes d'accès et de lecture des comptes ; aucune saisie n'est envoyée | Enable Banking, avec l'accès créé par l'utilisateur | `lib/data/banking/enable_banking_client.dart` | **À trancher** : les données bancaires sont reçues, pas envoyées ; partent l'identifiant d'accès de l'utilisateur, la banque et le pays, la durée du consentement, `psu_type`, `state` (aléatoire), l'URL de retour, le code de retour, les identifiants de session et de compte, la période et la clé de pagination. Déclarer par prudence « Infos financières › Autres », facultatif, pour le fonctionnement de l'app |
| Opérations et réglages du compte joint | L'autre téléphone, sur le Wi-Fi | `lib/data/link/`, ADR 0008 | Non collecté : chiffré de bout en bout entre les deux téléphones |
| Mesures techniques du lecteur de QR code | Google | `android/app/build.gradle.kts` (`play-services-code-scanner`) | Collecté : « Infos et performances des applis › Diagnostics » et « Identifiants de l'appareil ». Vérifier avec la [déclaration de ML Kit](https://developers.google.com/ml-kit/android-data-disclosure) |
| Fichier de sauvegarde | Dossier choisi par l'utilisateur | `lib/application/backup.dart` | Non collecté : transfert demandé par l'utilisateur, vers son propre espace |

- Chiffrement en transit : oui (HTTPS, TLS épinglé entre les téléphones).
- Suppression des données : désinstaller l'app ou effacer ses données ; aucune donnée chez l'auteur.

## Autres formulaires

- **Fonctionnalités financières** : à remplir par toutes les apps. Budget ne propose ni prêt, ni paiement, ni placement, ni conseil : il lit et classe. Choisir l'option la plus proche de la gestion de budget si elle existe, sinon « aucune ».
- **Publicité** : non. **Achats intégrés** : aucun.
- **Public visé** : 18 ans et plus, l'app parle de comptes bancaires.
- **Accès pour la revue** : tout s'utilise sans compte ni banque. Expliquer que la connexion bancaire demande un accès personnel à Enable Banking, et que le partage du compte joint demande deux téléphones.

## Permissions de l'app publiée

| Permission | Raison |
| --- | --- |
| `INTERNET` | Enable Banking ; lien entre les deux téléphones |
| `CHANGE_WIFI_MULTICAST_STATE` | Trouver l'autre téléphone sur le Wi-Fi (mDNS) |
| `USE_BIOMETRIC`, `USE_FINGERPRINT` | Signer les demandes à la banque avec l'empreinte ; la seconde vient d'`androidx.biometric` |
| `ACCESS_NETWORK_STATE` | Ajoutée par le lecteur de QR code de Google |
| `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` | Permission interne ajoutée par AndroidX |

Aucune ne demande l'accord de l'utilisateur à l'usage. Après un changement de dépendance : `aapt2 dump permissions <apk>`.
