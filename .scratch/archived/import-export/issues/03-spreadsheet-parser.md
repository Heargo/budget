# Lecture du tableur d'import

Status: resolved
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

- [x] `sample.xlsx` : nombres de dépenses, revenus et transferts attendus ; période du premier au dernier jour.
- [x] Date `46352` → 2026-11-26 ; `6.48` → −648 centimes en dépense, +648 en revenu.
- [x] Commentaire `"Carrefour "` → libellé `Carrefour` ; commentaire vide → nom de la catégorie.
- [x] Ligne en `USD` → absente des lignes, présente dans `errors` avec sa référence `Dépenses:7`.
- [x] Deux lignes identiques le même jour → deux ids différents ; reparser le même fichier → mêmes ids.
- [x] Fichier qui n'est pas un `.xlsx`, ou sans feuille reconnue → `SpreadsheetFormatError`.

## Baseline

`just test-summary` (develop, après X01) : 343 passed, 0 failed. `just e2e-summary` : 17 passed.

## Seams

- **Fonction pure `parseSpreadsheet(List<int> bytes)`** de `lib/domain/import/` sur la fixture synthétique `test/fixtures/import/sample.xlsx` (générée par un script versionné à côté) et sur des octets invalides : attrape les nombres de lignes par feuille, la période, la date en numéro de série, le signe et les centimes des montants, le libellé (espaces retirés, catégorie si vide), la ligne `USD` rejetée avec `Dépenses:7`, les ids déterministes et distincts pour deux lignes identiques, `SpreadsheetFormatError` sur un fichier non `.xlsx` ou sans feuille reconnue ; rate l'écriture en base et l'UI (E04).

## Red

- Fichiers de test : `test/domain/import/spreadsheet_parser_test.dart`, `test/fixtures/import/{sample,unknown_sheets,many_rows}.xlsx`, `test/fixtures/import/build_sample.py` (génère les trois : `python3 test/fixtures/import/build_sample.py`)
- Lancer : `export PATH=$HOME/.local/share/flutter/bin:$PATH; timeout 120 flutter test test/domain/import/spreadsheet_parser_test.dart`
- Fixture `sample.xlsx` : Dépenses = 9 lignes valides (ligne 10 blanche en `inlineStr` vide, ligne 11 compte EUR / transaction USD 9,00 → 10,00, 12 : 19.99, 13 : 0.29) + erreur `Dépenses:7` ; `many_rows.xlsx` : 290 lignes variées.
- 16 tests, 8 en échec (impl existante) :
  - accepts an EUR account row with USD transaction currency — ligne 11 rejetée (`Dépenses:11` en erreur)
  - labels an empty-comment transfer Virement — renvoie `Compte courant → Livret`
  - ignores a fully blank row — la ligne blanche donne l'erreur `Dépenses:10`
  - gives every id the form imp-<16 hex> — ids `imp--…` (hash signé)
  - keeps the id format on a 290-row workbook — idem `imp--…`
  - finds the rows of each sheet (9 dépenses attendues) — 8 à cause de la ligne 11 rejetée
  - rejects the USD row (1 erreur attendue) — 3 erreurs (lignes 10 et 11 en plus)
  - gives the same ids when parsing again (13 ids attendus) — la ligne 11 rejetée donne 12 ids
- Verts : arrondi 19.99 → −1999 et 0.29 → −29, et les autres tests existants.

- Correctifs review : seule `Devise du compte` contrôlée, transfert sans commentaire → `Virement`, id en 2 moitiés 32 bits (16 hex), ligne blanche ignorée, montant ≤ 0 → erreur de ligne. Reste 1 test rouge : `accepts an EUR account row whose transaction currency is USD` attend 2026-11-08 mais la fixture a le serial 46336 = 2026-11-10 (46352 = 11-26) ; le test est faux (il faudrait 46334 ou 2026-11-10).

## Review

Premier passage : fix first. Devise de la transaction contrôlée à tort (le spec ne regarde que la devise du compte) ; transfert sans commentaire libellé « A → B » au lieu de « Virement » ; ids `imp--…` (hash 64 bits signé en VM). Tests ajoutés (red), parseur corrigé (green), avec en plus les lignes blanches ignorées et les montants ≤ 0 en erreur. L'orchestrateur a corrigé une date attendue (série 46336 = 2026-11-10). Second passage : ship. Consider reportés dans `.scratch/FOLLOWUPS.md`.

## Answer

- `lib/domain/import/spreadsheet_parser.dart` (pur, `archive` + `xml`) : `parseSpreadsheet(bytes)` → `SpreadsheetImport { expenses, incomes, transfers, accounts, categories, from, to, errors }` ; feuilles repérées par nom et en-tête, colonnes par en-tête, chaînes partagées et `inlineStr`, dates série Excel en date locale (heure ignorée), centimes par `(v * 100).round()`, signe selon la feuille ; seule la devise du compte est contrôlée ; libellé = commentaire sans espaces, sinon catégorie (« Virement » pour un transfert) ; id `imp-` + FNV-1a 64 bits non signé (16 hex) sur le contenu et le rang parmi les lignes identiques ; `SpreadsheetFormatError` pour un fichier qui n'est pas un xlsx ou sans feuille reconnue.
- Fixtures synthétiques : `test/fixtures/import/sample.xlsx`, `unknown_sheets.xlsx`, `many_rows.xlsx` (290 lignes), générées par `test/fixtures/import/build_sample.py`.
- Vérifié : 364 passed (baseline 343), `just lint` propre. Pas d'UI.
