# 0009 Version et numéro de build

Status: accepted (2026-12-27)

L'app va être publiée sur le Play Store. La version était recopiée à la main à deux endroits (`pubspec.yaml`, `appVersion` des sauvegardes), avec un numéro de build `+1` qui ne bougeait pas. La règle vient de Nook (ADR 0025 de ce dépôt).

## Décision

- `pubspec.yaml` porte `majeur.mineur.correctif`, **sans `+N`** : la version que lit l'utilisateur.
- Elle se calcule depuis les titres des commits de `origin/main..HEAD`, hors fusions : version de `main` plus le niveau le plus haut. Partir de `main` évite de l'augmenter deux fois.
  - `type(scope)!: …`, quel que soit le type : majeur (la synchro du compte joint devient incompatible avec la version précédente) ;
  - `feat` : mineur ;
  - `fix`, `refactor`, `test`, `docs`, `chore`, `build`, `ci`, `perf`, `Revert "…"` : correctif.
- Tant que `main` est en `0.x`, la version attendue est `1.0.0` et les anciens titres ne sont pas contrôlés.
- `just version` l'écrit dans le pubspec et dans `appVersion`, et la commite sur `develop` ; `just version-check` la contrôle sans rien écrire (`tool/version.dart`).
- Le **numéro de build** (`versionCode`) est le nombre de commits, `git rev-list --count HEAD`, passé à Flutter par `--build-number` au moment de la publication. Jamais écrit à la main : Android et le Play Store ne comparent que lui.

## Conséquences

- La CI a besoin de l'historique complet (`fetch-depth: 0`).
- Les PR `develop` → `main` se fusionnent par un commit de fusion, jamais en squash ni en rebase, sinon le compte des commits pourrait baisser.
- Un titre de commit mal écrit change la version : à partir de la 1.0.0, `just version-check` le refuse.

## Écarté

- **Version posée à la main** : oubliée ou en double avec `appVersion`.
- **Numéro de build dans le pubspec** (`+N`) : un commit par envoi, et un oubli fait refuser l'envoi.
