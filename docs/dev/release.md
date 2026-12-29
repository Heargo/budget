# Publication

Un tag `vX.Y.Z` posé sur `main` construit l'AAB signé et le garde 90 jours en artefact, comme dans Nook. Rien n'est envoyé à Google : l'envoi se fait à la main dans la Play Console. Version et numéro de build : [ADR 0009](../adr/0009-version-et-numero-de-build.md).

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

5. **Télécharger** : GitHub, onglet Actions, exécution « Release », section « Artifacts », `budget-release-1.2.3-4.aab`. C'est l'AAB lui-même, pas un zip. Vérifier que l'exécution porte sur le commit de fusion attendu.
6. **Envoyer** : Play Console, Test interne, « Créer une release », y déposer le fichier. La promotion vers une autre piste se fait aussi dans la Play Console.

Le workflow refuse un tag qui n'est pas la version du pubspec, dont le numéro de build ne suit pas celui du tag précédent, ou qui n'est pas sur un commit de fusion de `main`, avant de lire le moindre secret. Ces contrôles viennent du commit tagué lui-même : ils évitent les erreurs, pas une attaque. Ce qui protège vraiment, c'est la règle sur les tags `v*` et l'environnement `production`, limité à ces tags.

Le dépôt est public : toute personne connectée à GitHub peut télécharger cet AAB. Il ne contient ni la clé ni les mots de passe.

La signature reste obligatoire : la Play Console refuse un AAB non signé ou signé avec la clé debug. Cette clé n'est qu'une **clé d'upload** ; avec Play App Signing, Google crée et garde celle de l'app distribuée. La première version suit le même chemin que les autres.

## Ce que le workflow attend de GitHub

Dans Settings › Environments › `production`, limité aux tags `v*`. À créer **avant** le premier tag : sinon GitHub le crée sans cette limite. Une approbation obligatoire est possible, pas nécessaire : rien ne part chez Google. Jamais dans les secrets du dépôt, lisibles par tous les workflows.

| Nom | Type | Contenu |
| --- | --- | --- |
| `BUDGET_KEYSTORE_BASE64` | secret | `base64 -w0` du fichier `.jks` de la clé d'upload |
| `BUDGET_KEYSTORE_PASSWORD` | secret | mot de passe du keystore |
| `BUDGET_KEY_ALIAS` | secret | alias de la clé (`upload`) |
| `BUDGET_KEY_PASSWORD` | secret | mot de passe de la clé |

Règles de `main` : PR obligatoire, contrôles de `check.yml` obligatoires, commit de fusion seulement. Tags `v*` : création réservée au mainteneur.

## En cas de problème

- **Tag refusé par les contrôles** : le supprimer sur GitHub **et** en local (`git tag -d vX.Y.Z`), sinon il compte encore dans le prochain numéro de build ; corriger sur `develop`, repasser par `main`, puis taguer de nouveau.
- **Build en échec** : relancer le job depuis GitHub. Sans `BUDGET_KEYSTORE_BASE64`, il échoue au lieu de signer avec la clé debug.
- **« Version code already used »** : ce bundle est déjà arrivé. Vérifier dans la Play Console ; pour en renvoyer un, garder le tag, ajouter un commit et faire une nouvelle version, qui prend le numéro suivant.
- **Clé d'upload perdue ou divulguée** : demander sa réinitialisation dans la Play Console (signature de l'app), créer une nouvelle clé, remplacer les secrets. Google garde la clé de l'app : les téléphones installés ne sont pas touchés.
- **Lire une trace d'erreur** : les symboles de chaque version sont dans les artefacts de son exécution, `symbols-vX.Y.Z`, gardés 90 jours. Les télécharger pour les garder plus longtemps.
