# Conformité Play Store : données, confidentialité, fiche

Status: ready-for-agent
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

- [ ] Un test échoue si la sauvegarde Android est réactivée.
- [ ] Chaque affirmation de la page de confidentialité et du formulaire de données renvoie à un endroit du code ou à la documentation d'un service.
- [ ] Textes et images aux formats demandés par Google (longueurs, dimensions), vérifiés par une commande.
- [ ] L'utilisateur a relu la page de confidentialité et la fiche.
