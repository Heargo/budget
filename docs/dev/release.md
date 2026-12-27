# Publication

Une version part sur la piste de **test interne** du Play Store quand un tag `vX.Y.Z` est posé sur `main` et approuvé. Version et numéro de build : [ADR 0009](../adr/0009-version-et-numero-de-build.md).

## Publier une version

1. **Essayer sur un téléphone** ce que les tests ne couvrent pas et que la version touche : connexion à la banque, synchro du compte joint, scan du QR code, sauvegarde et restauration. `just apk` donne un APK du même code ; signé par une autre clé que celle du Play Store, il ne s'installe pas par-dessus la version Play.
2. **Version** : `just version` sur `develop`, arbre propre. Elle écrit la version et le numéro de build (`1.2.3+4`), qui augmente de 1 à chaque tag, et les commite. La relancer si des commits s'ajoutent, ou si un tag a été posé depuis.
3. **PR `develop` → `main`** : `check.yml` doit passer. Fusionner par un **commit de fusion**, jamais en squash ni en rebase.
4. **Tag** sur le commit de fusion :

   ```bash
   git fetch origin
   ```

   ```bash
   git tag v1.2.3 origin/main
   ```

   ```bash
   git push origin v1.2.3
   ```

5. **Approuver** : GitHub, onglet Actions, exécution « Release », environnement `production`. L'AAB est alors construit, signé, contrôlé et envoyé.
6. **Promouvoir** vers une autre piste : à la main, dans la Play Console.

Le workflow refuse un tag qui n'est pas la version du pubspec, dont le numéro de build ne suit pas celui du tag précédent, ou qui n'est pas sur un commit de fusion de `main`, avant de lire le moindre secret. Ces contrôles viennent du commit tagué lui-même : ils évitent les erreurs, pas une attaque. Ce qui protège vraiment, c'est l'approbation et la règle sur les tags `v*`. **Avant d'approuver, vérifier que l'exécution porte sur le commit de fusion attendu.**

Une exécution en attente d'approbation bloque la suivante : approuver ou refuser avant de poser un autre tag.

**La toute première version** s'envoie à la main dans la Play Console (`just aab`, lancé sur le commit de fusion de `main`, celui qui recevra le tag) : l'action d'envoi demande une app qui a déjà un bundle. Poser son tag, mais refuser l'approbation : ce numéro de build est déjà pris.

## Ce que le workflow attend de GitHub

Dans Settings › Environments › `production`, avec approbation obligatoire et limité aux tags `v*`. Jamais dans les secrets du dépôt, lisibles par tous les workflows.

| Nom | Type | Contenu |
| --- | --- | --- |
| `BUDGET_KEYSTORE_BASE64` | secret | `base64 -w0` du fichier `.jks` de la clé d'upload |
| `BUDGET_KEYSTORE_PASSWORD` | secret | mot de passe du keystore |
| `BUDGET_KEY_ALIAS` | secret | alias de la clé (`upload`) |
| `BUDGET_KEY_PASSWORD` | secret | mot de passe de la clé |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | variable | `projects/<numéro>/locations/global/workloadIdentityPools/<pool>/providers/<provider>`, avec le **numéro** du projet |
| `GCP_SERVICE_ACCOUNT` | variable | adresse du compte de service |

Règles de `main` : PR obligatoire, contrôles de `check.yml` obligatoires, commit de fusion seulement. Tags `v*` : création réservée au mainteneur.

## Accès à Google, sans clé

Le workflow échange le jeton d'identité de GitHub contre un accès de courte durée (Workload Identity Federation). Côté Google Cloud :

1. Activer les API Google Play Android Developer (`androidpublisher.googleapis.com`), IAM Service Account Credentials (`iamcredentials.googleapis.com`) et Security Token Service (`sts.googleapis.com`), puis créer un compte de service, sans rôle sur le projet.
2. Créer un pool et un fournisseur OIDC, émetteur `https://token.actions.githubusercontent.com`, avec
   - les correspondances `google.subject=assertion.sub`, `attribute.repository=assertion.repository` et `attribute.environment=assertion.environment` ;
   - la condition `assertion.repository == 'Heargo/budget' && assertion.environment == 'production'`.
3. Donner au pool, pour `attribute.repository/Heargo/budget`, le rôle `roles/iam.workloadIdentityUser` sur le compte de service.
4. Dans la Play Console, inviter le compte de service avec le droit de publier sur les pistes de test de cette app seulement.

Ne jamais créer de clé JSON pour ce compte.

## En cas de problème

- **Tag refusé avant l'envoi** : le supprimer sur GitHub **et** en local (`git tag -d vX.Y.Z`), sinon il compte encore dans le prochain numéro de build ; corriger sur `develop`, repasser par `main`, puis taguer de nouveau.
- **Envoi en échec, rien reçu par Google** : relancer le job depuis GitHub, avec une nouvelle approbation.
- **« Version code already used »** : ce bundle est déjà arrivé. Vérifier dans la Play Console ; pour en renvoyer un, garder le tag, ajouter un commit et faire une nouvelle version, qui prend le numéro suivant.
- **App encore en brouillon dans la Play Console** : Google peut refuser `status: completed`. Terminer les formulaires, ou passer `status: draft` dans `release.yml` le temps de la première publication.
- **Clé d'upload perdue ou divulguée** : demander sa réinitialisation dans la Play Console (signature de l'app), créer une nouvelle clé, remplacer les secrets. Google garde la clé de l'app : les téléphones installés ne sont pas touchés.
- **Accès Google suspect** : désactiver le fournisseur dans Google Cloud et retirer le compte de service de la Play Console.
- **Lire une trace d'erreur** : les symboles de chaque version sont dans les artefacts de son exécution, `symbols-vX.Y.Z`, gardés 90 jours. Les télécharger pour les garder plus longtemps.
