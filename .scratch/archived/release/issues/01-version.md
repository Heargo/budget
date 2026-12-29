# Version calculée depuis les commits

Status: resolved
Type: task
Blocked by: aucun
UI: non

Spec: `.scratch/release/spec.md` › « Version »

Modèle : `src/tools/scripts/lib/version.dart`, `bin/version.dart` et leurs tests, dans `/home/hugo/dev/nook`. À adapter, pas à copier tel quel : un seul pubspec, titres `type(scope)!: …`, pas de `compatibleFrom`, pas de dépendance à `analyzer`.

## À faire

- `tool/version.dart` (commande) et sa logique pure testable à part : niveau d'un titre, version suivante, lecture et écriture du pubspec.
- `just version` : sur `develop` et arbre propre seulement, récupère `main`, écrit la version et commite `chore: version X.Y.Z`. Relancée, elle ne change rien.
- `just version-check` : contrôle sans rien écrire, pour la CI ; `--base <réf>` et `--no-fetch`.
- `pubspec.yaml` : retirer `+1`. Le numéro de build vient de `--build-number` (O02).
- `appVersion` (`lib/application/backup.dart`), recopié à la main aujourd'hui : écrit par `just version` en même temps que le pubspec, et comparé par `just version-check`.
- `just lint` et la CI analysent aussi `tool/`.
- ADR 0009 (version et numéro de build), `docs/dev/rules.md` (commandes, `tool/`, format des titres avec `!`, types `build`, `ci`, `perf`) et `docs/dev/workflow.md` si une étape change.

## Critères d'acceptation

- [x] `fix` seul : correctif ; un `feat` parmi des `fix` : mineur, correctif à 0 ; un `feat!` ou un `fix(x)!` : majeur, le reste à 0.
- [x] Sans commit depuis `main`, la version ne bouge pas ; relancer `just version` ne crée aucun commit.
- [x] `main` en `0.1.0` : `1.0.0`, quels que soient les titres.
- [x] Hors de `develop` ou avec un arbre non propre : refus, rien n'est écrit.
- [x] `just version-check` échoue si la version n'est pas celle attendue, si `appVersion` diffère du pubspec, ou, à partir de la 1.0.0, si un titre est hors format, en disant quoi faire. Les commits de fusion et `Revert "…"` sont acceptés.
- [x] Les tests de la commande tournent dans un dépôt git temporaire, jamais dans celui-ci.
- [x] Une sauvegarde exportée porte la version du pubspec dans `app`, et le contrat `v1.json` ne change pas.

Ne pas lancer `just version` pour de vrai dans ce ticket : la 1.0.0 se pose à la première publication (O06).

## Baseline

1854 tests, « All tests passed » (`just test-summary` sur `c338cc3` ; seuls des fichiers de `.scratch/` ont changé depuis). `just lint` propre.

## Seams

Aucun écran, aucune frontière mockée : git est le vrai, dans un dépôt temporaire.

1. **Fonctions publiques de `tool/src/version.dart`** (Dart pur) : `nextVersion(String base, Iterable<String> titles)`, `invalidTitles(Iterable<String> titles)`, `pubspecVersion(String yaml)`, `withPubspecVersion(String yaml, String version)`, `appVersionOf(String dartSource)`, `withAppVersion(String dartSource, String version)`. Tests : `test/tool/version_test.dart`. Attrape les règles de niveau et de réécriture ; rate git et les codes de sortie.
2. **Commande `dart run tool/version.dart [--check] [--base <réf>] [--no-fetch]`**, lancée par son chemin absolu depuis un dépôt git temporaire (avec un `origin` local) qui contient un `pubspec.yaml` et un `lib/application/backup.dart` minimaux. Tests : `test/tool/version_command_test.dart`. Attrape branche, arbre non propre, commit, relance, codes de sortie et messages ; rate l'appel par `just`. La commande agit sur le dépôt du dossier courant. Le dépôt temporaire fixe son auteur git et ignore la configuration de la machine (`GIT_CONFIG_GLOBAL=/dev/null`), et les variables `GIT_*` héritées sont retirées.
3. **Le dépôt lui-même** : un test vérifie que `appVersion` est la version de `pubspec.yaml` et que celle-ci n'a pas de `+N`. La version écrite dans une sauvegarde reste couverte par les tests existants.

## Red

- Fichiers de test : `test/tool/version_test.dart`, `test/tool/version_command_test.dart`, `test/tool/version_repo_test.dart`
- Lancer : `timeout 120 flutter test test/tool`
- En échec : 19 tests, une ligne chacun :
  - `nextVersion fix, refactor, test, docs, chore, build, ci, perf, Revert: patch` — `tool/src/version.dart` n'existe pas (compilation)
  - `nextVersion one feat among fixes: minor, patch back to 0` — idem, `nextVersion` manque
  - `nextVersion a "!" on any type: major, the rest back to 0` — idem
  - `nextVersion no commit since main: unchanged` — idem
  - `nextVersion main in 0.x: 1.0.0 whatever the titles` — idem
  - `invalidTitles accepts every type, with or without scope and "!", and Revert` — `invalidTitles` manque
  - `invalidTitles returns the titles out of format` — idem
  - `pubspec pubspecVersion reads the version without "+build"` — `pubspecVersion` manque
  - `pubspec withPubspecVersion writes it without "+build", keeps the rest` — `withPubspecVersion` manque
  - `appVersion appVersionOf reads the constant` — `appVersionOf` manque
  - `appVersion withAppVersion rewrites the constant only` — `withAppVersion` manque
  - `pubspec.yaml has no "+N" and appVersion is its version` — le pubspec porte `0.1.0+1`
  - `just version writes both files and commits "chore: version X.Y.Z", from the version of main; run again, changes nothing` — `tool/version.dart` n'existe pas (code 255)
  - `just version main in 0.1.0+1: 1.0.0, without "+N"` — idem
  - `just version fetches main before computing; --no-fetch keeps the local one; --base counts from that ref` — idem
  - `just version refused outside develop or on a dirty tree, nothing written` — idem
  - `just version-check expected version, with merge and Revert commits, detached HEAD as in CI: passes and writes nothing` — idem
  - `just version-check fails on an unexpected version, a different appVersion or a title out of format, saying what to do` — idem
  - `just version-check main in 0.x: 1.0.0 expected, old titles not checked` — idem

## Green

- Fichiers : `tool/version.dart`, `tool/src/version.dart`, `justfile`, `pubspec.yaml`, `lib/application/backup.dart` (commentaire), `docs/adr/0009-version-et-numero-de-build.md`, `docs/dev/rules.md`, `docs/dev/workflow.md`
- Changement : commande de version (logique pure dans `tool/src/`), recettes `just version` et `just version-check`, `just lint` étendu à `tool`, `+1` retiré du pubspec, ADR 0009 et docs. `just version` n'a pas été lancé sur ce dépôt.
- Suite : 1873 réussis, 0 échoué (baseline 1854, plus les 19 nouveaux) ; `just lint` propre
- Questions ouvertes : `just version-check --no-fetch` échoue ici tant que la 1.0.0 n'est pas posée (attendu, O06), la CI de O03 échouera de même sur une PR ouverte avant ; aucune CI d'analyse n'existe encore, `tool/` y sera couvert par `just lint` (O03)

## Review

Verdict : fix first, un point : les tests d'export et de restauration comparaient la sauvegarde à `v1.json` octet pour octet, version de l'app comprise, et auraient cassé au passage en 1.0.0. Corrigé : l'attendu prend `appVersion`, `v1.json` ne change pas. Remarques traitées : règle « avant la 1.0.0 » à un seul endroit (`beforeFirstRelease`), fichier absent signalé par un message. Corrections relues par l'orchestrateur, sans seconde review.

## Answer

- `tool/version.dart` et sa logique `tool/src/version.dart` ; `just version`, `just version-check` ; `+1` retiré ; ADR 0009.
- Tant que `main` est en `0.x`, la version attendue est 1.0.0, même sans commit.
- Vérifié : 1873 tests, « All tests passed », sur une copie du dépôt passée en 1.0.0 ; `just lint` propre. `just version` n'a pas été lancé sur ce dépôt : `just version-check` y échoue donc jusqu'à O06, c'est attendu.
