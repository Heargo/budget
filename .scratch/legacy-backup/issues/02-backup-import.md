# Importer la sauvegarde de l'ancienne app

Status: ready-for-agent
Type: task
Blocked by: L01
UI: oui

Spec: `../spec.md` (Décisions)

## À faire

- Réglages › Données : la ligne devient « Importer depuis une autre app » ; `pickFile` sans filtre d'extension ; le contenu choisit l'aperçu (tableur E04 ou sauvegarde).
- Aperçu de la sauvegarde sur les écrans d'E04 : nom du fichier, nombres (dépenses, revenus, virements), période, correspondances des comptes et des catégories, rejets, « déjà importées ».
- Écriture : ids `imp-mm-<uid>`, déduplication avec les opérations déjà importées d'un tableur (compte, date, montant signé, libellé), catégories et comptes créés avec couleur, icône, budget, archivage (spec).
- Soldes : solde d'ouverture des comptes créés calculé pour retrouver `account_balance` ; pour un compte existant, écart affiché et interrupteur « Ajuster le solde d'ouverture ».

## Critères d'acceptation

- [ ] Sur la démo, importer `sample.mmbackup` : les opérations sont en base, source `imported`, et un second import n'ajoute rien.
- [ ] Après l'import du tableur `sample.xlsx` puis de la sauvegarde qui couvre les mêmes opérations, il n'y a aucun doublon.
- [ ] Un compte créé a, après import, exactement le solde de `account_balance`.
- [ ] Compte existant : avec l'interrupteur, son solde devient celui de l'ancienne app ; sans l'interrupteur, son solde d'ouverture ne bouge pas.
- [ ] Une catégorie créée a le budget, la couleur et l'icône attendus.
- [ ] Un fichier non reconnu affiche « Fichier non reconnu ».
- [ ] E2E : importer `sample.mmbackup` depuis Réglages, puis voir le solde du livret dans Comptes.
