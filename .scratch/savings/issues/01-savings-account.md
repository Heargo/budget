# Marquer un compte comme compte d'épargne

Status: claimed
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

`flutter test` : ~1280 tests verts (après V01), plus les instables connus.

## Seams

- **Données et sauvegarde** : migration Drift testée (base au schéma précédent → colonne `is_savings`, lignes gardées, `false`), dépôt de comptes en mémoire, codec de sauvegarde (export / restauration avec et sans le champ), détection par le nom à l'import (fonction pure du domaine) et `DemoData` (Livret A épargne) : attrape la persistance, la compatibilité des sauvegardes, la détection ; rate l'UI.
- **Feuille de compte et Comptes en test widget** (`pumpApp`, `DemoData`) par l'interrupteur « Compte d'épargne » (`Key('account.savings')`) et la pastille « Épargne » (`Key('accounts.card.<id>.savings')`) : attrape création et modification, pastille affichée / retirée ; rate le rendu exact.
- **E2E `integration_test/savings_account_test.dart`** : Comptes › modifier Compte joint › activer Compte d'épargne › la pastille apparaît.

## Red

## Green

## Review

## Answer
