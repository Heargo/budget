# budget

App Android de gestion de budget en Flutter : dépenses, revenus et virements par catégorie, plusieurs comptes, tableau de bord des dépenses du mois, statistiques, prévision des dépenses du mois et du solde des comptes, synchro avec la banque à l'ouverture (Enable Banking) et régularisation des saisies. Le cadrage est dans [docs/product/BRAINSTORM.md](docs/product/BRAINSTORM.md). Structure, couches, tests et commandes sont dans [docs/dev/rules.md](docs/dev/rules.md) : lis-le avant de toucher au code.

## Branches

Tout le développement se fait sur `develop`, directement : pas de branche `feat/*`, pas de worktree. Avant le premier commit, vérifie `git branch --show-current` ; si ce n'est pas `develop`, arrête-toi et demande. Promotion par une PR `develop` → `main`. Ne pousse jamais directement sur `main`. Ne commite jamais de fichier `.env`, `secrets.json`, `*.pem` ni aucun secret.

## Développer un ticket

Suis [docs/dev/workflow.md](docs/dev/workflow.md) : red, green, puis review, chacun dans son subagent (`.claude/agents/tdd-*.md`), avec le fichier du ticket comme passage de relais, puis la suite E2E pour les tickets d'UI. L'ordre des tickets est `.scratch/ROADMAP.md`.

## Tickets

Issues et specs en markdown local, sous `.scratch/<feature>/` (`spec.md` + `issues/NN-slug.md`). Les tickets résolus partent dans `.scratch/archived/<feature>/` dans le commit qui les résout. Domaine : `GLOSSARY.md` et `docs/adr/`.
