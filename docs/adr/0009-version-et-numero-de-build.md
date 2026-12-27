# 0009 Version et numéro de build

Status: accepted (2026-12-27)

L'app va être publiée sur le Play Store. La version était recopiée à la main à deux endroits (`pubspec.yaml`, `appVersion` des sauvegardes), avec un numéro de build `+1` qui ne bougeait pas. La règle vient de Nook (ADR 0025 de ce dépôt).

## Décision

- `pubspec.yaml` porte `majeur.mineur.correctif+N`. La première partie est la version que lit l'utilisateur, `N` le numéro de build (`versionCode`), le seul qu'Android et le Play Store comparent.
- Elle se calcule depuis les titres des commits de `origin/main..HEAD`, hors fusions : version de `main` plus le niveau le plus haut. Partir de `main` évite de l'augmenter deux fois.
  - `type(scope)!: …`, quel que soit le type : majeur (la synchro du compte joint devient incompatible avec la version précédente) ;
  - `feat` : mineur ;
  - `fix`, `refactor`, `test`, `docs`, `chore`, `build`, `ci`, `perf`, `Revert "…"` : correctif.
- Tant que `main` est en `0.x`, la version attendue est `1.0.0` et les anciens titres ne sont pas contrôlés.
- `just version` écrit les deux dans le pubspec, la version seule dans `appVersion`, et les commite sur `develop` ; `just version-check` la contrôle sans rien écrire (`tool/version.dart`).
- Le **numéro de build augmente de 1 à chaque nouveau tag de release** `vX.Y.Z` (décision de l'utilisateur, 2026-12-27), comme dans Nook, jamais selon les commits : le plus grand numéro des tags, plus 1. Sans tag, 1 : `fr.heargo.budget` n'a jamais été distribué. Un commit déjà tagué se compare aux versions d'avant lui seulement, pour que la publication puisse le contrôler.

## Conséquences

- Le contrôle de version a besoin de l'historique et des tags (`fetch-depth: 0`).
- Entre deux tags, tous les builds portent le même numéro : ils s'installent l'un sur l'autre, mais le numéro ne dit pas de quel commit vient un APK.
- Poser un tag périme le numéro d'une PR déjà ouverte : relancer `just version`.
- Les PR `develop` → `main` se fusionnent par un commit de fusion, jamais en squash ni en rebase, sinon la publication ne peut pas recalculer la version depuis les commits fusionnés.
- Un titre de commit mal écrit change la version : à partir de la 1.0.0, `just version-check` le refuse.

## Écarté

- **Version posée à la main** : oubliée ou en double avec `appVersion`.
- **Numéro de build égal au nombre de commits** (première règle, jamais publiée) : il saute de plusieurs dizaines entre deux versions et demande l'historique complet à chaque build.
