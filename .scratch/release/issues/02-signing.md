# Identité de l'app, signature et AAB

Status: ready-for-agent
Type: task
Blocked by: O01
UI: non

Spec: `.scratch/release/spec.md` › « Identifiant » et « Signature »

## À faire

- `applicationId` : `fr.heargo.budget`. Suivre toutes ses copies : schéma de retour de la banque dans `AndroidManifest.xml`, `bankCallbackLink` (`lib/domain/auth_browser.dart`), `scheme=` et `package=` de `docs/bank-callback/index.html`, tests. Le `namespace` Kotlin reste `dev.budget.budget`.
- La page `docs/bank-callback/` est publiée depuis `main` et sert aussi l'app déjà installée : elle doit marcher avec l'ancienne et la nouvelle jusqu'à la bascule. Écrire dans le ticket comment, et quand retirer l'ancien.
- Build debug : `applicationIdSuffix = ".debug"`, nom « Budget debug ». Son retour de la banque ne doit pas ouvrir l'app de release ; s'il n'est pas pris en charge, le dire dans `rules.md`.
- `just aab` : `flutter build appbundle --release --obfuscate`, `--build-number` = nombre de commits. Échoue sans clé de release, au lieu de se rabattre sur la clé debug.
- `just apk` : même numéro de build ; garde le repli sur la clé debug, avec l'avertissement.
- Le numéro de build se calcule à un seul endroit, partagé avec la CI ; il échoue sur un clone superficiel (`git rev-parse --is-shallow-repository`).
- La clé se lit dans `android/key.properties`, ou dans des variables d'environnement pour la CI. Aucun mot de passe en argument de commande ni dans les logs.
- `README.md`, `docs/dev/rules.md` : commandes, et procédure `keytool` pour créer la clé d'upload **hors du dépôt**. L'agent ne crée pas la clé : c'est l'utilisateur (O06).

## Critères d'acceptation

- [ ] `just aab` sans clé échoue avec un message clair ; avec une clé d'essai jetable créée hors du dépôt, l'AAB est signé par elle (`jarsigner -verify`), puis la clé d'essai est supprimée.
- [ ] L'APK porte le nouvel identifiant, la version du pubspec et le nombre de commits (`aapt2 dump badging`).
- [ ] Debug et release ont deux identifiants différents.
- [ ] Un clone superficiel fait échouer le calcul du numéro de build.
- [ ] Le retour de la banque arrive toujours (tests existants adaptés), et l'ancien identifiant ne reste que là où la transition le demande.
- [ ] `git status` ne montre aucune clé ni `key.properties`.

## À savoir

Le nouvel identifiant est une **nouvelle app** pour Android : l'ancienne reste à côté, avec ses données. Le passage se fait par sauvegarde et restauration, et la connexion à la banque comme le partage du compte joint sont à refaire (procédure dans O06).

## Conception (orchestrateur)

- **Retour de la banque pendant la transition.** La nouvelle app préfixe son `state` : `fr.heargo.budget.<uuid>`. La page choisit l'app d'après ce préfixe, dans une liste fermée de deux identifiants écrits dans la page ; `state` sans préfixe, absent ou inconnu : l'ancienne app. Aucune valeur de l'URL ne sert à construire `scheme=` ou `package=`. L'ancien identifiant se retire de la page une fois l'ancienne app désinstallée des deux téléphones (fin d'O06).
- **Manifeste** : schéma de retour `${applicationId}`, nom de l'app par un placeholder (`appLabel`). Le debug écoute donc `fr.heargo.budget.debug`, que la page n'ouvre jamais : retour de la banque non pris en charge en debug, à écrire dans `rules.md`.
- **Numéro de build** : `scripts/build-number.sh`, seul endroit du calcul, utilisé par `just apk`, `just aab` et la CI. Écrit le nombre sur la sortie standard ; clone superficiel ou hors dépôt : code 1, message sur la sortie d'erreur, rien sur la sortie standard. Les recettes doivent s'arrêter si le script échoue (affectation séparée, pas un `$(…)` en argument).
- **Clé** : `android/key.properties`, sinon les variables `BUDGET_KEYSTORE` (chemin), `BUDGET_KEYSTORE_PASSWORD`, `BUDGET_KEY_ALIAS`, `BUDGET_KEY_PASSWORD`. Configuration incomplète : échec qui nomme ce qui manque, jamais la valeur. Le refus d'un AAB sans clé est dans Gradle (toute tâche de bundle release), pas seulement dans la recette.

## Baseline

1873 tests, « All tests passed » (après O01). `just lint` propre.

## Seams

1. **Fichiers du dépôt lus par un test Dart** (`test/android_manifest_test.dart`, `test/android_gradle_test.dart`, comme B07) : schéma et nom par placeholders, identifiant, suffixe debug, `namespace` inchangé. Rate le comportement de Gradle, vérifié par de vrais builds à la conclusion.
2. **`BankConnection` derrière `MockClient`** (tests existants) : `state` envoyé préfixé, retour accepté sur `fr.heargo.budget://bank-callback`, `state` différent toujours refusé.
3. **`scripts/build-number.sh`** dans un dépôt git temporaire, et la **page `docs/bank-callback/index.html`** : son script est exécuté avec `node` s'il est présent dans le `PATH`, sinon le test est ignoré avec sa raison ; il vérifie la cible pour un `state` préfixé, sans préfixe, absent, inconnu et malveillant (`state=fr.evil.app.x`, `state=;package=…`), sur Android et ailleurs.
