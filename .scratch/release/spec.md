# Publication sur le Play Store

Status: proposed (2026-12-27)

Demande du 2026-12-27 : préparer le dépôt, public sur GitHub, à publier Budget sur le Play Store, avec une version incrémentée automatiquement comme dans Nook. Première cible : le **test interne** (nos deux téléphones). La production viendra après, hors de cette feature.

## Version

Règle reprise de Nook (ADR-0025 et `docs/dev/release.md` de ce dépôt), adaptée aux commits de Budget.

- `pubspec.yaml` porte `majeur.mineur.correctif+N`. L'utilisateur lit la première partie (`versionName`) ; `N` est le numéro de build.
- Elle se calcule depuis les titres des commits de `origin/main..HEAD`, hors fusions : version de `main` plus le niveau le plus haut. Partir de `main` évite de l'augmenter deux fois.

| Titre | Niveau |
| --- | --- |
| `type(scope)!: …` (n'importe quel type) | majeur : la synchro du compte joint devient incompatible avec la version précédente |
| `feat: …` | mineur |
| `fix`, `refactor`, `test`, `docs`, `chore`, `build`, `ci`, `perf` | correctif |

- Première version : `1.0.0`. Tant que `main` est en `0.x`, c'est la version attendue et les anciens titres ne sont pas contrôlés.
- **Numéro de build** (`versionCode`) : `+1` à chaque nouveau tag `vX.Y.Z`, comme dans Nook (décidé par l'utilisateur le 2026-12-27, à la place du nombre de commits). Écrit par `just version`, jamais à la main. Android et le Play Store ne comparent que lui ; il doit croître à chaque envoi.
- Conséquences : le contrôle de version a besoin de l'historique et des tags (`fetch-depth: 0`), et les PR `develop` → `main` se fusionnent par un commit de fusion, jamais en squash ni en rebase : la publication recalcule la version depuis les commits fusionnés.

## Identifiant

`fr.heargo.budget`, sur le modèle de `fr.heargo.nook`, à la place de `dev.budget.app` (décidé par l'utilisateur le 2026-12-27). Définitif dès le premier envoi. C'est le bon moment pour changer : passer au Play Store demande de toute façon une réinstallation.

## Signature

- Play App Signing : Google garde la clé de l'app, nous gardons une **clé d'upload**, remplaçable auprès de Google si elle est perdue ou volée.
- La clé et ses mots de passe ne sont jamais dans le dépôt : `android/key.properties` et un `.jks` hors du dépôt en local, secrets de l'environnement GitHub `production` en CI.
- Un AAB destiné au Play Store n'est jamais signé avec la clé debug : le build échoue.
- L'app installée par le Play Store et un APK fait ici n'ont pas la même signature : l'un ne met pas l'autre à jour. Le debug a donc son propre identifiant (`.debug`) et cohabite.

## Publication

1. `develop` : `just version` écrit et commite la version.
2. PR `develop` → `main` : la CI contrôle version, lint et tests.
3. Fusion, puis tag `vX.Y.Z` posé sur `main` par le mainteneur.
4. Le tag lance le workflow : contrôles, puis AAB signé, gardé en artefact. L'envoi se fait à la main dans la Play Console, comme dans Nook (décidé par l'utilisateur le 2026-12-29, à la place de l'envoi automatique). La clé d'upload n'est lisible que dans l'environnement `production`, limité aux tags `v*`.
5. Promotion vers une autre piste : à la main, dans la Play Console.

Dépôt public : aucun secret n'est accessible à une PR, jamais de `pull_request_target`, actions tierces épinglées par SHA, `permissions` minimales.

## À confirmer par l'utilisateur

- **Pré-releases GitHub** : proposition de les arrêter (`apk.yml` supprimé). Elles sont signées avec une clé debug, et chaque exécution de la CI en crée sans doute une nouvelle : un build n'en mettrait alors pas un autre à jour.
- **Licence** : aucune aujourd'hui, donc personne n'a le droit de réutiliser le code. Choix à faire, sans effet sur le Play Store.

## Hors périmètre

- La production. Avant elle : vérifier que les conditions d'Enable Banking permettent une diffusion à des tiers, et faire le test fermé si Google le demande pour le compte.
- iOS, F-Droid, promotion automatique entre pistes, notes de version générées.
