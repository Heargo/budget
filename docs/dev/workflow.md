# Workflow de développement

On développe un ticket en commençant par les tests : **red** (tests qui échouent), **green** (le code qui les fait passer), **review**, puis les **tests E2E** pour les tickets d'UI. Tu es l'orchestrateur : les subagents `tdd-red`, `tdd-green` et `tdd-review` (`.claude/agents/`) font le travail, et le fichier du ticket sert de passage de relais entre eux.

Entrée : le chemin d'un ticket, `.scratch/<feature>/issues/NN-slug.md`. Le suivant est la première ligne non cochée de `.scratch/ROADMAP.md` dont tous les bloquants sont cochés.

## Tickets

- Une feature par dossier : `.scratch/<feature>/spec.md` (décisions) et `.scratch/<feature>/issues/NN-slug.md` (un fichier par ticket, numérotés depuis `01`).
- En tête de ticket : `Status:` (`ready-for-agent`, `ready-for-human`, `needs-info`, `claimed`, `resolved`, `wontfix`), `Blocked by:` (codes de tickets), `UI: oui|non`.
- Chaque feature a une lettre (liste dans `.scratch/ROADMAP.md`) : `S02` = `.scratch/entry/issues/02-*.md`.
- Un ticket résolu part avec `git mv` dans `.scratch/archived/<feature>/issues/`, dans le commit qui le résout. Quand tous les tickets d'une feature sont archivés, son `spec.md` suit.

## Budget

Ça tourne sur un forfait Claude, donc chaque token compte :

- Tu lis le ticket et lances des commandes git/test courtes ; les subagents lisent le code. Laisse-leur l'exploration.
- Fais passer chaque run de tests dans `tail` ou un `grep` sur la ligne de résumé (`just test-summary`, `just e2e-summary`). Ces deux recettes nomment chaque test en échec (`FAIL …`) : un échec de baseline se note par son nom, jamais comme un simple compteur, et un nom qui change d'un run à l'autre se signale.
- Les briefs suivent les modèles ci-dessous, remplis. Les subagents mettent le détail dans le ticket et répondent par un bloc court.
- Pour réessayer une étape, continue le même subagent avec `SendMessage`, qui garde son contexte.
- Un ticket par run.
- Les agents `tdd-*` se chargent au démarrage d'une session. S'il en manque un, lance un agent `general-purpose` avec `model: sonnet` et commence le brief par « Suis `.claude/agents/tdd-<étape>.md`. »

## 1. Charger le ticket

Lis le ticket, et la section du `spec.md` qu'il cite. Annonce son titre. Mets `Status: claimed`.

Terminé quand : tu sais dire chaque comportement du ticket en une ligne, et s'il a de l'UI.

## 2. Baseline

1. `git status --short` est vide. Sinon, arrête-toi et demande. Exception : F01 crée le projet.
2. Travaille sur `develop`, et seulement sur `develop` : ni branche `feat/*`, ni worktree, jamais `main`. `git branch --show-current` doit répondre `develop` ; sinon, arrête-toi et demande.
3. Lance `just test-summary`. Note le résultat dans le ticket sous `## Baseline`.

Terminé quand : `## Baseline` est dans le ticket. Une baseline rouge est acceptable : elle est notée, et les étapes suivantes s'y comparent.

## 3. Choisir et valider les seams

Propose 1 à 3 seams : les interfaces publiques par lesquelles passeront les tests. Dans budget, ce sont en général :

- une **fonction ou un type public de `lib/domain/`**, testé directement (Dart pur, `today` passé en paramètre) ;
- un **dépôt ou DAO de `lib/data/`** sur une base Drift en mémoire, ou le **client Enable Banking** derrière un `MockClient` HTTP ;
- un **cas d'usage / provider de `lib/application/`** dans un `ProviderContainer` (base en mémoire, `Clock` fixe) ;
- un **écran** en test widget (`pumpApp`, données `DemoData`), par ce que voit et touche l'utilisateur ;
- un **test E2E** `integration_test/` sur l'app complète (Linux desktop, Xvfb), pour le parcours principal d'un ticket d'UI.

Une ligne par seam : ce qu'il attrape, ce qu'il rate.

Puis valide-les toi-même, sans demander à l'utilisateur. Les seams passent quand tout ceci tient :

- Chaque comportement de l'étape 1 est atteint par au moins un seam.
- Chaque seam est une interface publique : une fonction ou un type exporté, un provider, ce que voit un utilisateur sur l'écran (texte, `Semantics`, `Key` documentée). Jamais un membre privé ni l'arbre interne d'un widget.
- Chaque seam est d'un des types ci-dessus, ou le ticket ou `spec.md` le nomme.
- À eux tous, ils ne mockent que les frontières listées dans `docs/dev/rules.md` (HTTP Enable Banking, stockage sécurisé, clé Keystore, biométrie, `Clock`, navigateur). La base n'est jamais mockée : Drift en mémoire.
- Il y en a au plus 3. Plus, c'est que le ticket est trop gros : propose un découpage et arrête-toi.

Si une vérification échoue, corrige les seams et revalide. Ne demande à l'utilisateur que si aucun ensemble de seams ne passe, en nommant la vérification qui échoue.

Terminé quand : les seams sont écrits dans le ticket sous `## Seams`, chacun avec sa ligne.

## 4. Red

Lance `tdd-red` :

> Ticket : `<chemin du ticket>`. Les seams sont dans le ticket. Baseline : `<ligne de résumé>`. Section du spec : `<titre dans spec.md, ou aucune>`.

Puis lance toi-même la commande de `## Red` à travers `tail -15` et vérifie qu'elle échoue comme décrit. Indexe les fichiers de test : `git add <fichiers de test>`.

Terminé quand : les nouveaux tests sont rouges pour la raison donnée par le rapport, et indexés.

## 5. Green

Lance `tdd-green` :

> Ticket : `<chemin du ticket>`. Les tests rouges sont indexés ; ne les modifie pas.

Puis vérifie :

- `git diff --name-only` ne liste aucun fichier de test (`test/`, `integration_test/`).
- La commande de `## Red` passe (`tail -15`).
- `just lint 2>&1 | tail -5` est propre.

Si une vérification échoue, ou si l'agent signale un test qu'il croit faux, continue-le une fois avec `SendMessage` et le problème exact. Un second échec : note-le dans le ticket (`## Comments`), passe le ticket en `needs-info` et passe au suivant.

Terminé quand : toutes les vérifications passent.

## 6. Review

Lance `tdd-review` :

> Ticket : `<chemin du ticket>`. Relis `git diff HEAD`.

- **ship** : passe à l'étape 7.
- **fix first** : continue `tdd-green` avec `SendMessage` et les lignes `Must fix`, relance les vérifications de l'étape 5, puis continue `tdd-review` avec `SendMessage` pour revérifier les corrections seulement. En mode autonome, pas besoin d'accord : on corrige tant que c'est dans le périmètre du ticket.

Terminé quand : le verdict est `ship`.

## 7. E2E (tickets d'UI seulement)

Lance `just e2e-summary` : toute la suite `integration_test/` doit passer. Pour un écran nouveau ou très changé, prends une capture (`just shot <test>`, voir `integration_test/README.md`) et regarde la mise en page à 0,5 d'échelle.

Terminé quand : la suite E2E passe, ou le problème est corrigé via `tdd-green` et revérifié.

## 8. Conclure

1. Résume : le titre du ticket, les fichiers modifiés (`git diff HEAD --stat`), le résultat de la suite comparé à la baseline, les éventuelles lignes `Consider`.
2. Ajoute `## Answer` au ticket (ce qui a été construit, les décisions prises, ce qui a été vérifié et comment), mets `Status: resolved`, et `git mv` le ticket vers `.scratch/archived/<feature>/issues/`. Coche sa ligne dans `.scratch/ROADMAP.md`.
3. Commite sur `develop` sous la forme `<type>(<scope>): <résumé>`, terminé par « Resolve `<code du ticket>` ». Ne commite que les fichiers de ce ticket.

Rien n'est poussé sans demande de l'utilisateur. La promotion se fait par une PR `develop` → `main`, après `just version`, fusionnée par un commit de fusion (ADR 0009).

Pas de doc utilisateur pour l'instant : l'étape de documentation de relief est retirée.
