# Lecture du tableur d'import

Status: ready-for-agent
Type: task
Blocked by: M01
UI: non

Spec: `../spec.md` (Import tableur)

## À faire

- `parseSpreadsheet(List<int> bytes) → SpreadsheetImport` pur dans `lib/domain/import/` (dépendances `archive` et `xml`) : feuilles `Dépenses`, `Revenus`, `Transferts` repérées par leur nom et leurs en-têtes, chaînes partagées, dates en numéro de série Excel, montants en centimes.
- `SpreadsheetImport` : lignes typées (`ImportedEntry { sheet, date, account, category, amount, comment }`, `ImportedTransfer { date, from, to, amount, comment }`), comptes et catégories distincts avec leur nombre de lignes, période couverte, erreurs par ligne (`feuille:ligne`, raison).
- Id déterministe de chaque ligne (`imp-` + hash, rang parmi les lignes identiques) calculé ici.
- Fixture synthétique `test/fixtures/import/sample.xlsx` (une douzaine de lignes, trois feuilles, une ligne en `USD`, deux lignes identiques le même jour, un commentaire vide, des espaces de fin) et le script versionné qui la génère. Jamais le fichier réel de l'utilisateur.

## Critères d'acceptation

- [ ] `sample.xlsx` : nombres de dépenses, revenus et transferts attendus ; période du premier au dernier jour.
- [ ] Date `46352` → 2026-11-26 ; `6.48` → −648 centimes en dépense, +648 en revenu.
- [ ] Commentaire `"Carrefour "` → libellé `Carrefour` ; commentaire vide → nom de la catégorie.
- [ ] Ligne en `USD` → absente des lignes, présente dans `errors` avec sa référence `Dépenses:7`.
- [ ] Deux lignes identiques le même jour → deux ids différents ; reparser le même fichier → mêmes ids.
- [ ] Fichier qui n'est pas un `.xlsx`, ou sans feuille reconnue → `SpreadsheetFormatError`.
