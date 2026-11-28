# Importer la sauvegarde de l'ancienne app

Status: resolved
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

## Baseline

`just test-summary` : All tests passed (498).

## Seams

- **Cas d'usage de `lib/application/import.dart`** dans un `ProviderContainer` (Drift en mémoire `DemoData`, `Clock` fixe), sur `test/fixtures/legacy/sample.mmbackup` lu par `readLegacyBackup` : aperçu (correspondances, compteurs, déjà importées, écarts de solde des comptes existants) et écriture (ids `imp-mm-<uid>`, second import sans ajout, pas de doublon après `sample.xlsx` puis sauvegarde qui recouvre les mêmes opérations, solde d'un compte créé = `account_balance`, interrupteur d'ajustement d'un compte existant, catégorie créée avec budget / couleur / icône / archivage, compte inactif sans opération non proposé, opération sans catégorie importée). Pour le test anti-doublon, la fixture ou un tableur construit dans le test doit contenir des lignes identiques à des opérations de la sauvegarde. Attrape chaque règle d'écriture ; rate l'UI.
- **Réglages en test widget** (`pumpApp`, `FakeFileGateway`) : la ligne « Importer depuis une autre app » ouvre le sélecteur sans filtre d'extension ; une sauvegarde ouvre l'aperçu de sauvegarde (nom, nombres, période, correspondances, écart de solde, interrupteur), un `.xlsx` l'aperçu tableur d'E04, un autre fichier « Fichier non reconnu » ; confirmer importe. Montants : espaces `intl` (U+202F, U+00A0). Attrape le câblage ; rate le vrai sélecteur Android.
- **E2E** `integration_test/` : importer `sample.mmbackup` depuis Réglages, puis voir le solde du livret dans Comptes.

## Red

- Fichiers de test : `test/application/import_legacy_backup_test.dart`, `test/ui/screens/settings/import_legacy_backup_test.dart`, `integration_test/import_legacy_backup_test.dart` (écrit, non lancé) ; helpers `test/helpers/import_fixtures.dart` (`sampleBackupGateway`, `unknownFileGateway`) et `test/helpers/fake_file_gateway.dart` (`pickRequests`) ; libellé adapté dans `test/ui/screens/settings/export_backup_test.dart`, `test/ui/screens/settings/import_spreadsheet_test.dart`, `integration_test/import_spreadsheet_test.dart`.
- Lancer : `timeout 150 flutter test test/application/import_legacy_backup_test.dart test/ui/screens/settings/import_legacy_backup_test.dart test/ui/screens/settings/import_spreadsheet_test.dart test/ui/screens/settings/export_backup_test.dart` ; E2E : `just e2e-file import_legacy_backup_test.dart`
- En échec : 
  - `import_legacy_backup_test.dart` (application) : tout le fichier, erreur de compilation (`previewLegacyImport`, `applyLegacyImport`, `LegacyImportPreview`, `LegacyImportChoices` absents). 15 tests : aperçu compteurs/période, correspondances, noms sans casse ni accents, ids `imp-mm-*`, sans catégorie, second import, doublon après tableur, solde d'un compte créé, couleur/type des comptes créés, compte inactif absent, catégorie créée, catégorie archivée, compte existant sans interrupteur, écart affiché, compte existant avec interrupteur.
  - UI `import_legacy_backup_test.dart` : 10 tests, la ligne et la feuille n'ont pas le nouveau libellé, `pickFile` reçoit encore `['xlsx']`, le contenu `.mmbackup` donne l'erreur d'E04 (aperçu, correspondances, pas d'interrupteur, écart + interrupteur, import, soldes dans Comptes, second import, « Fichier non reconnu »). `a workbook still opens the spreadsheet preview` passe déjà (garde-fou).
  - `import_spreadsheet_test.dart` (UI) : `the sheet summarises the file` et `export_backup_test.dart` (UI) : `the Données section lists three rows` — attendent « Importer depuis une autre app ».
  - E2E : échoue au libellé de la ligne (non lancé).

### API publique attendue (green)

Dans `lib/application/import.dart` (écriture dans une seule transaction Drift, comme `applyImport`) :
- `Future<LegacyImportPreview> previewLegacyImport(Ref ref, LegacyBackup backup)` ; `Future<ImportResult> applyLegacyImport(Ref ref, LegacyImportPreview preview, LegacyImportChoices choices)` (`imported` = opérations écrites, un virement compte 1).
- `LegacyImportPreview` : `expenses` (entrées < 0), `incomes`, `transfers`, `scheduled`, `uncategorized`, `rejected` (`backup.errors.length`) : `int` ; `from`, `to` : `DateTime` (min / max des opérations et virements) ; `alreadyImported` : `int` (opérations de la sauvegarde déjà en base par id `imp-mm-*`, ou déjà importées d'un tableur : mêmes compte après correspondance, jour, montant signé, libellé ; un virement est déjà importé si sa jambe `:out` l'est) ; `accountMatches` / `categoryMatches` : `Map<String, String?>` par NOM (id existant ou null), comptes inactifs ou archivés sans opération exclus, correspondance sans casse ni accents ; `BalanceGap? balanceGapFor(String accountName, Map<String, String?> accountChoices)` : null pour un compte créé, sinon `BalanceGap{ int legacyBalance, int balanceAfterImport }` (solde actuel + mouvements restant à importer).
- `LegacyImportChoices({Map<String, String?> accounts, Map<String, String?> categories, bool adjustOpeningBalance = false})`.
- Écriture : comptes créés avec `ColorRef.custom(argb)`, `AccountKind.savings` si `isSavings` sinon `current`, solde d'ouverture = `balance − mouvements importés` ; compte existant : ouverture inchangée, sauf `adjustOpeningBalance` (solde = `balance`). Catégories créées : `ColorRef.custom`, budget `monthlyLimit`, `archived`, icônes `products→courses`, `transport→transport`, `present→cadeau`, `home→maison`, `heart`/`cafe`… au choix, défaut `dots` (les tests fixent seulement les trois premières et `home→maison`). Un virement de la sauvegarde sans équivalent : jambes `imp-mm-<uid>:out` / `:in`.
- `importSessionProvider` choisit l'aperçu selon le contenu (xlsx, sinon `readLegacyBackup`, sinon erreur « Fichier non reconnu ») ; `pickFile(extensions: const [])` = sans filtre.

UI (clés et libellés) :
- Ligne `settings.data.import` et titre de la feuille : « Importer depuis une autre app ».
- Aperçu sauvegarde : nom du fichier ; résumé `importSummary` (« 4 dépenses · 1 revenu · 2 virements ») ; `import.period` « Du 15 oct. 2026 au 20 nov. 2026 » (`DateFormat.yMMMd`) ; `import.scheduled` « 2 paiements réguliers » ; `import.uncategorized` « 1 opération sans catégorie » ; `import.alreadyImported` « 7 déjà importées » (affiché si > 0) ; `import.account.<nom>` / `import.category.<nom>` / `import.choice.<id>` / `import.rejected` / `import.confirm` comme E04 ; `import.balanceGap.<nom du compte>` (texte contenant le solde de l'ancienne app et le solde ici après import, ex. `1 234,56 €`, `3 931,13 €`) pour un compte existant ; `import.adjustOpening` (Switch, « Ajuster le solde d'ouverture », absent tant qu'aucun écart de compte existant) ; bouton « Importer 7 opérations », « 0 opération à importer ».
- Fichier non reconnu : `import.error` contenant « Fichier non reconnu », pas de `import.confirm`.
- Les deux fichiers ARB (fr, en) pour chaque nouveau texte.

## Green

- Fichiers : `lib/application/import.dart`, `lib/ui/screens/settings/import_spreadsheet_sheet.dart`, `lib/data/files/system_file_gateway.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : `previewLegacyImport` / `applyLegacyImport` (aperçu, déduplication par id et par clé compte/jour/montant/libellé contre les imports tableur, soldes d'ouverture, catégories et comptes créés avec couleur/icône/budget/archivage, interrupteur d'ajustement) ; `importSessionProvider` choisit tableur puis sauvegarde puis « Fichier non reconnu », `pickFile` sans filtre ; la feuille d'E04 affiche l'aperçu de sauvegarde (période, paiements réguliers, sans catégorie, déjà importées, écart de solde, interrupteur) ; libellés renommés.
- Suite : All tests passed (524) contre 498 en baseline ; lint propre ; aucun fichier de test modifié. `SystemFileGateway` passe à `FileType.any` quand la liste est vide.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/application/import.dart:~290-480 — `KnownOperation`/`_key`/`skippedFor` et les doublons de logique d'écriture (comptes, catégories, virements) recoupent `previewImport`/`applyImport` ; envisager d'extraire la déduplication et la création de compte/catégorie communes plutôt que d'avoir deux chemins parallèles.
  - lib/application/import.dart:`ImportSession` avec deux champs nullables (`preview`/`legacy`) et le `if/else` de l'UI : une `sealed class` (tableur | sauvegarde) éviterait les tests de nullité et le `else { return; }` mort.
  - lib/application/import.dart:`importSessionProvider` — `SpreadsheetFormatError('unrecognised file')` réutilisé pour un fichier non reconnu : le nom du type ne dit plus la vérité.
  - lib/ui/screens/settings/import_spreadsheet_sheet.dart:~400 — `'$name · ${l10n.importBalanceGap(...)}'` assemble du texte hors ARB ; mettre le nom dans le placeholder du message.
  - lib/ui/screens/settings/import_spreadsheet_sheet.dart:~15 — commentaire de doc > 80 colonnes ; le nom `showImportSpreadsheetSheet`/clé `settingsImportSpreadsheet` ne reflète plus « autre app ».
  - Le `_legacyIcon` renvoie `cafe`→`restaurant` ; les icônes non listées tombent sur `dots` (voulu par le ticket).

## Answer

`previewLegacyImport` / `applyLegacyImport` (`lib/application/import.dart`) : aperçu (compteurs, période, paiements réguliers, sans catégorie, rejets, déjà importées, correspondances, écart de solde des comptes existants) et écriture dans une transaction (ids `imp-mm-<uid>`, déduplication par id puis par compte / jour / montant signé / libellé contre les imports tableur, solde d'ouverture des comptes créés pour retrouver `account_balance`, interrupteur « Ajuster le solde d'ouverture » pour les comptes existants, comptes et catégories créés avec couleur, icône, type, budget, archivage). `importSessionProvider` lit n'importe quel fichier et reconnaît tableur ou sauvegarde, sinon « Fichier non reconnu » ; `SystemFileGateway` passe à `FileType.any` sans extensions. La feuille d'E04 sert aux deux formats ; libellé « Importer depuis une autre app ». Vérifié : 26 tests, `just test-summary` 524 verts, lint propre, `just e2e-summary` 26 verts ; hors dépôt sur les vrais fichiers de l'utilisateur : tableur de novembre (58) puis sauvegarde → 1 675 opérations ajoutées, 58 reconnues déjà importées, soldes identiques à l'ancienne app (Principal 178,49 €, Livret A 21 350 €, LDDS 430 €), second import sans ajout.
