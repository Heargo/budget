# Marquer un compte comme compte d'épargne

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md` (Compte d'épargne). Maquette : Comptes › crayon › « Compte d'épargne ».

## À faire

- `Account.isSavings` + migration Drift (`just schema-dump`, test de migration : colonne présente, lignes gardées, `false` par défaut).
- Feuille de compte : interrupteur « Compte d'épargne » (création et modification) ; carte de Comptes : pastille « Épargne ».
- Sauvegarde JSON : `isSavings` exporté ; absent ⇒ `false` ; fixture contrat mise à jour.
- Imports (ancienne app, tableur) : détection par le nom (livret, épargne, LDDS, LEP, PEL).
- `DemoData` : Livret A en épargne.
- Libellés fr / en.

## Critères d'acceptation

- [ ] Migration : une base au schéma précédent garde ses comptes, tous à `isSavings = false`.
- [ ] Activer « Compte d'épargne » sur Compte joint, enregistrer : persisté, pastille « Épargne » sur sa carte ; le désactiver la retire.
- [ ] Export puis restauration : l'état est gardé ; une sauvegarde sans le champ se restaure avec `false`.
- [ ] Import : « Livret A », « LDDS », « Compte Épargne » ⇒ épargne ; « Compte courant » ⇒ non.
- [ ] `DemoData` : Livret A est un compte d'épargne.
- [ ] E2E : Comptes › modifier Compte joint › activer Compte d'épargne › la pastille apparaît.

## Baseline

## Seams

## Red

## Green

## Review

## Answer
