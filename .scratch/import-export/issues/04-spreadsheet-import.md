# Importer un tableur

Status: ready-for-agent
Type: task
Blocked by: E03, E01, Z02
UI: oui

Spec: `../spec.md` (Import tableur)

## À faire

- `TransactionSource.imported` (texte `imported`, pas de migration) ; badge « Importé » dans les listes d'opérations ; le rapprochement (Z01/Z02) peut lier une opération importée à une transaction bancaire mais n'en fait jamais une « Saisie non trouvée ».
- Cas d'usage `previewImport(SpreadsheetImport)` → correspondances proposées (comptes et catégories : existant de même nom sans casse ni accents, sinon nouveau), nombre de lignes déjà importées (même id) et déjà saisies (même compte, date et montant qu'une opération non importée).
- Cas d'usage `applyImport(preview, choices)` : crée les comptes et catégories nouveaux, écrit les opérations (virements en paire avec `transferId`) dans **une** transaction Drift, ignore les déjà importées et, si l'interrupteur est actif, les déjà saisies.
- Feuille « Importer un tableur » (maquette) : `pickFile(['xlsx'])`, résumé (nom du fichier, N dépenses · N revenus · N virements, période), correspondances des comptes puis des catégories (toucher une ligne ouvre la liste des choix : existants + « Nouveau compte » / « Nouvelle catégorie »), interrupteur « Ignorer les opérations déjà saisies (N) », lignes rejetées repliées, bouton « Importer N opérations ». Message final « N opérations importées ».

## Critères d'acceptation

- [ ] `sample.xlsx` sur `DemoData` : « Courses » associée à la catégorie existante, une catégorie inconnue en « Nouvelle catégorie », « Principal » en « Nouveau compte » par défaut.
- [ ] Changer « Principal » → « Compte courant » : les opérations arrivent sur le compte courant.
- [ ] Un transfert donne deux opérations opposées avec le même `transferId`, exclues des dépenses du mois.
- [ ] Importer deux fois le même fichier : la seconde fois, « 0 opération à importer ».
- [ ] Ligne déjà saisie à la main : ignorée avec l'interrupteur actif, importée sinon.
- [ ] Après import, une synchro (`FakeBankSource`) ne crée aucune « Saisie non trouvée » pour les opérations importées.
- [ ] E2E : Réglages → Importer un tableur → `sample.xlsx` (`FakeFileGateway`) → Importer → les opérations importées apparaissent avec le badge « Importé ».
