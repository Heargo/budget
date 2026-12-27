# Version calculée depuis les commits

Status: ready-for-agent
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

- [ ] `fix` seul : correctif ; un `feat` parmi des `fix` : mineur, correctif à 0 ; un `feat!` ou un `fix(x)!` : majeur, le reste à 0.
- [ ] Sans commit depuis `main`, la version ne bouge pas ; relancer `just version` ne crée aucun commit.
- [ ] `main` en `0.1.0` : `1.0.0`, quels que soient les titres.
- [ ] Hors de `develop` ou avec un arbre non propre : refus, rien n'est écrit.
- [ ] `just version-check` échoue si la version n'est pas celle attendue, si `appVersion` diffère du pubspec, ou, à partir de la 1.0.0, si un titre est hors format, en disant quoi faire. Les commits de fusion et `Revert "…"` sont acceptés.
- [ ] Les tests de la commande tournent dans un dépôt git temporaire, jamais dans celui-ci.
- [ ] Une sauvegarde exportée porte la version du pubspec dans `app`, et le contrat `v1.json` ne change pas.

Ne pas lancer `just version` pour de vrai dans ce ticket : la 1.0.0 se pose à la première publication (O06).
