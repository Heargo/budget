# Conformité Play Store : données, confidentialité, fiche

Status: resolved
Type: task
Blocked by: O02
UI: non

## À faire

- **Sauvegarde automatique d'Android** : le manifeste ne règle pas `android:allowBackup`, actif par défaut. Android peut donc copier la base dans la sauvegarde Google du téléphone, alors que la page de confidentialité dit que les données restent sur le téléphone. La désactiver, transfert d'appareil à appareil compris (`dataExtractionRules`), avec un test du manifeste. La sauvegarde de l'app (V01, export) reste le moyen de changer de téléphone.
- `docs/privacy/index.html` et `docs/terms/` : la page dit que l'app « n'est pas proposée à des tiers », ce qui devient faux avec une diffusion. La relire en entier face au code. Contact : adresse à demander à l'utilisateur, ne pas publier la sienne de soi-même.
- `docs/dev/play-store.md` : réponses préparées pour la Play Console, chacune avec sa preuve dans le code : sécurité des données (Enable Banking, lecteur de QR code de Google), fonctionnalités financières, public visé, publicité, accès pour la revue (l'app s'utilise sans banque). Relire les formulaires actuels de Google, qui changent.
- `store/` : titre, description courte et longue en français et en anglais, icône 512 × 512, image de présentation, captures faites avec `DemoData`, jamais de vraies données. Ne rien annoncer qui ne marche pas : pas de verrouillage biométrique.
- Permissions : liste de celles de l'AAB, chacune justifiée ; retirer celles qui ne servent pas.
- `targetSdk` : vérifier le minimum exigé par Google à cette date.

## Critères d'acceptation

- [x] Un test échoue si la sauvegarde Android est réactivée.
- [x] Chaque affirmation de la page de confidentialité et du formulaire de données renvoie à un endroit du code ou à la documentation d'un service.
- [x] Textes et images aux formats demandés par Google (longueurs, dimensions), vérifiés par une commande.
- [ ] L'utilisateur a relu la page de confidentialité et la fiche.

## Règles relevées dans l'aide de Google (2026-12-27)

- Cible : API 36 minimum pour les nouvelles apps et les mises à jour depuis le 31 août 2026 (developer.android.com/google/play/requirements/target-sdk). L'APK actuel cible 36.
- Fiche (answer/9859152, answer/9866151) : titre 30 caractères ; description courte 80, sans émoji ni ponctuation répétée ; longue 4000. Icône PNG 32 bits 512 × 512, 1024 Ko au plus. Image de présentation 1024 × 500, JPEG ou PNG 24 bits sans alpha. 2 à 8 captures, PNG ou JPEG, 8 Mo au plus, côtés de 320 à 3840 px, grand côté au plus 2,3 fois le petit.
- Test interne : 100 testeurs au plus ; formulaire « Sécurité des données » non exigé tant que l'app n'est que sur cette piste (answer/10787469).
- Collecte = données envoyées hors de l'appareil ; exemptés : traitement local, chiffrement de bout en bout (answer/10787469). Le classement de l'accès à Enable Banking est à raisonner et à faire relire, pas à affirmer.
- Fonctionnalités financières : déclaration à remplir par tous, même sans fonctionnalité financière (answer/13849271).
- Production avec un compte personnel créé après le 13 novembre 2023 : test fermé, 12 testeurs pendant 14 jours d'affilée (answer/14151465).
- Sauvegarde (developer.android.com/identity/data/autobackup) : `allowBackup` vaut `true` par défaut ; copie dans le Google Drive de l'utilisateur, chiffrée de bout en bout à partir d'Android 9 avec un verrouillage d'écran. À partir d'Android 12, `false` peut laisser actif le transfert entre appareils chez certains fabricants : il faut aussi `dataExtractionRules`, avec des exclusions dans `cloud-backup` **et** `device-transfer`, car une section absente laisse le mode actif.

## Review

Deux passages, « fix first » chacun, points corrigés :

- Le sélecteur de fichiers d'Android laisse une copie du fichier choisi dans le cache de l'app : une clé PEM importée y restait en clair. `SystemFileGateway` l'efface après lecture, après une erreur et après une annulation. Si Android tue l'app pendant le choix, la copie est effacée au lancement suivant (`eraseLostCopies`, depuis `main.dart`).
- Textes : ce qui part vers Enable Banking, mesures du lecteur de QR code, banques françaises et euros, code de la banque dans l'adresse reçue par GitHub.
- Captures en PNG 24 bits sans alpha, vérifiées par le test ; l'écran Synchro remplacé par les catégories.

Dernières corrections relues par l'orchestrateur, sans troisième review.

## Answer

- Sauvegarde d'Android coupée, transfert entre appareils compris, avec un test du manifeste.
- `docs/dev/play-store.md` : réponses pour la Play Console, chacune avec sa preuve. `store/` : textes et captures en français et en anglais, icône, image de présentation ; `just store-shots` refait les captures.
- Pages de confidentialité et de conditions relues face au code.
- Non vérifié : l'effacement de la copie sur un vrai téléphone (testé avec un canal simulé). L'ancienne app `dev.budget.app` garde ses copies jusqu'à sa désinstallation.
- Reste à l'utilisateur : relire la page de confidentialité et la fiche, donner une adresse de contact, trancher la déclaration « Infos financières » (`play-store.md`). Suivi dans O06.
