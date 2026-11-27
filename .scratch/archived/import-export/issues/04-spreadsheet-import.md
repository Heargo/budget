# Importer un tableur

Status: resolved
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

- [x] `sample.xlsx` sur `DemoData` : « Courses » associée à la catégorie existante, une catégorie inconnue en « Nouvelle catégorie », « Principal » en « Nouveau compte » par défaut.
- [x] Changer « Principal » → « Compte courant » : les opérations arrivent sur le compte courant.
- [x] Un transfert donne deux opérations opposées avec le même `transferId`, exclues des dépenses du mois.
- [x] Importer deux fois le même fichier : la seconde fois, « 0 opération à importer ».
- [x] Ligne déjà saisie à la main : ignorée avec l'interrupteur actif, importée sinon.
- [x] Après import, une synchro (`FakeBankSource`) ne crée aucune « Saisie non trouvée » pour les opérations importées.
- [x] E2E : Réglages → Importer un tableur → `sample.xlsx` (`FakeFileGateway`) → Importer → les opérations importées apparaissent avec le badge « Importé ».

## Baseline

`just test-summary` (develop, après E02) : 391 passed, 0 failed. `just e2e-summary` : 19 passed (137 s).

## Seams

- **Cas d'usage `previewImport` / `applyImport`** dans un `ProviderContainer` (base `DemoData` en mémoire, `Clock` fixe, `parseSpreadsheet` sur `test/fixtures/import/sample.xlsx`) : attrape les correspondances proposées (catégorie existante, nouvelle catégorie, nouveau compte), le changement de correspondance d'un compte, le transfert en paire avec `transferId` et hors des dépenses du mois, le ré-import à 0 ligne, la ligne déjà saisie ignorée ou importée selon l'interrupteur, et l'absence de « Saisie non trouvée » après une synchro `FakeBankSource` ; rate l'UI.
- **Réglages → Importer un tableur** en test widget (`pumpApp`, démo, `FakeFileGateway` dont `pickResult` rend `sample.xlsx`) : attrape le résumé (nom, compteurs, période), les correspondances et leur liste de choix, l'interrupteur « Ignorer les opérations déjà saisies (N) », les lignes rejetées, « Importer N opérations », le message final, et le badge « Importé » ; rate le sélecteur Android réel.
- **E2E `integration_test/import_spreadsheet_test.dart`** : Réglages → Importer un tableur → `sample.xlsx` → Importer → opérations avec le badge « Importé ».

Note : si `sample.xlsx` (E03) ne contient pas les noms du ticket (« Courses », « Principal », une catégorie inconnue, une ligne qui recoupe une opération de `DemoData`), adapter `test/fixtures/import/build_sample.py` sans casser les tests de E03.

## Red

- Fichiers de test : `test/application/import_spreadsheet_test.dart`, `test/ui/screens/settings/import_spreadsheet_test.dart`, `integration_test/import_spreadsheet_test.dart`, `test/helpers/import_fixtures.dart` (`sampleImportGateway()`). `sample.xlsx` et `build_sample.py` étendus (3 dépenses : « Carrefour City » 23,40 le 26/11 sur Compte courant = tx-09 de la démo, « Primeur » et « Péage » sur le compte « Principal ») ; `spreadsheet_parser_test.dart` ajusté (12 dépenses, 3 comptes, Courses 6, Transport 2, 16 ids), toujours vert.
- Lancer : `timeout 120 flutter test test/application/import_spreadsheet_test.dart test/ui/screens/settings/import_spreadsheet_test.dart` ; E2E : `just e2e-file import_spreadsheet`
- Contrat inventé par les tests (à créer) :
  - `lib/application/import.dart` : `previewImport(Ref, SpreadsheetImport) -> Future<ImportPreview>` (`accountMatches`, `categoryMatches` : `Map<String, String?>` nom du fichier -> id existant, `null` = nouveau ; `alreadyImported`, `alreadyEntered` : int) ; `applyImport(Ref, ImportPreview, ImportChoices) -> Future<ImportResult>` (`imported` : int) ; `ImportChoices({Map<String,String?> accounts = {}, Map<String,String?> categories = {}, bool skipAlreadyEntered = true})`, les choix l'emportent sur le défaut de l'aperçu.
  - « N opérations » compte des lignes du fichier (un virement = 1 ; sur sample.xlsx : 16 lignes valides, 1 déjà saisie, 15 par défaut, 16 interrupteur éteint). Un virement écrit 2 jambes (14 + 17 = 31 opérations après import par défaut). Un compte créé : solde d'ouverture 0.
  - UI (clés) : `settings.data.import`, `import.period`, `import.account.<nom fichier>`, `import.category.<nom fichier>`, `import.choice.<id existant>` / `import.choice.new`, `import.skipEntered` (Switch), `import.rejected` (plié ; déplié montre `Dépenses:7`). Textes : « Importer un tableur », « sample.xlsx », « 12 dépenses · 2 revenus · 2 virements », « Nouveau compte », « Nouvelle catégorie », « Ignorer les opérations déjà saisies (1) », « Importer 15 opérations », « 15 opérations importées », « 0 opération à importer », badge « Importé ». Après l'import la feuille se ferme et l'app revient à l'accueil (comme la restauration) ; les réglages rouverts proposent « 0 opération à importer ».
- En échec : 9 tests (391 passent toujours)
  - `test/application/import_spreadsheet_test.dart` (fichier entier, 12 tests : previews, correspondances, création comptes/catégories, opérations importées, changement de compte, de catégorie, virement + dépenses du mois 289143, ré-import, déjà saisie actif/inactif, synchro sans « Saisie non trouvée ») — `lib/application/import.dart` et `TransactionSource.imported` n'existent pas (erreur de compilation).
  - UI, résumé du fichier — la ligne « Importer un tableur » ne fait rien, pas de feuille.
  - UI, correspondances proposées — idem.
  - UI, toucher une correspondance de compte liste les choix — idem.
  - UI, liste des choix de catégorie — idem.
  - UI, interrupteur (1) et bouton 15/16 — idem.
  - UI, lignes rejetées pliées — idem.
  - UI, Importer : message et badge « Importé » — idem.
  - UI, second import « 0 opération à importer » — idem.
  - E2E `integration_test/import_spreadsheet_test.dart` — « sample.xlsx » introuvable, la feuille n'existe pas.

## Green

- Fichiers : `lib/application/import.dart`, `lib/ui/screens/settings/import_spreadsheet_sheet.dart`, `lib/domain/model/transaction_source.dart`, `lib/domain/reconciliation/reconciliation.dart`, `lib/application/sync.dart`, `lib/application/entry.dart`, `lib/ui/screens/add/add_screen.dart`, `lib/ui/screens/dashboard/summary_sections.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `TransactionSource.imported` (badge « Importé ») ; `previewImport`/`applyImport` (ids de ligne = ids de transaction, virement `<id>:out`/`<id>:in`, une transaction Drift, comptes à solde 0 et catégories `dots` sans budget, couleur suivante de la palette) ; feuille « Importer un tableur » branchée dans les réglages ; `foldName` (sans casse ni accents) dans le domaine ; la synchro inclut les opérations importées dans le rapprochement mais `reconcile` ne les signale jamais « Saisie non trouvée » ; une opération importée reste modifiable (montant/date).
- Suite : 411 réussis, 0 échoué (baseline 391 + 20 nouveaux) ; lint propre ; `just e2e-file import_spreadsheet` vert ; aucun fichier de test modifié.
- Questions ouvertes : la preview lit comptes/catégories/transactions par `db.select(...).get()` (comme `restorePreviewProvider`), car `watchAll().first` ne rend pas sous le faux temps des tests widget ; « déjà saisie » est évalué avec les correspondances proposées (pas celles changées dans la feuille) ; motifs de lignes rejetées traduits côté UI depuis les codes anglais du parseur.

### Red, ajout (review : « déjà saisie » selon les correspondances choisies)

- Aucune nouvelle fonction exigée : `applyImport` doit recalculer « déjà saisie » avec `choices.accounts` ; l'UI doit recalculer le compte de l'interrupteur et du bouton (par ex. `preview.alreadyEnteredFor(accountChoices)` côté implémentation, au choix).
- Lancer : `timeout 120 flutter test test/application/import_spreadsheet_test.dart test/ui/screens/settings/import_spreadsheet_test.dart`
- En échec : 3 nouveaux tests
  - application, ligne « Principal » (fichier construit à la main, 11/11 20, -42,00) recoupant tx-08 une fois « Principal » → Compte courant : doit être ignorée (0 importée), elle est importée.
  - application, `accounts: {'Compte courant': null}` : « Carrefour City » doit être importée sur un nouveau compte (16 lignes), elle est ignorée (15).
  - widget, « Compte courant » → Compte joint : « (0) » et « Importer 16 opérations » attendus, le compte reste à (1) / 15.
- Garde-fou déjà vert (pas rouge) : la même ligne « Principal » est importée avec l'interrupteur éteint.

## Review

Premier passage : fix first. « Déjà saisie » calculé avec les correspondances proposées, pas celles choisies dans la feuille : doublon si l'utilisateur associe « Principal » au compte courant, ligne ignorée à tort dans le cas inverse, compteurs faux. Tests ajoutés (red), calcul avec le compte effectif (green). Second passage : ship. Vérifiés par la review : opérations importées jamais « Saisie non trouvée », une seule transaction, ni paiements programmés ni réglages touchés, ré-import idempotent, aucun texte en dur. Consider dans `.scratch/FOLLOWUPS.md`.

## Answer

- Domaine : `TransactionSource.imported` (badge « Importé ») ; `foldName` (sans casse ni accents) ; `reconcile` ne produit jamais de `MissingEntryItem` pour une opération importée, qui reste rapprochable.
- Application (`lib/application/import.dart`) : `previewImport` (correspondances proposées, déjà importées par id, opérations non importées gardées pour le calcul) ; `enteredIdsFor` / `alreadyEnteredFor` / `rowsToImport` selon les choix effectifs ; `applyImport` crée comptes (solde d'ouverture 0) et catégories (icône par défaut, couleur suivante, sans budget), écrit les opérations (virement : `<id>:out` / `<id>:in` avec un `transferId` commun) dans une transaction Drift.
- UI : feuille « Importer un tableur » (sélecteur `xlsx`, résumé, correspondances comptes puis catégories avec liste de choix, interrupteur « Ignorer les opérations déjà saisies (N) », lignes rejetées repliées, « Importer N opérations », message final, retour à l'accueil).
- Fixture : `sample.xlsx` étendue (lignes « Principal », recoupement avec tx-09) ; tests E03 ajustés.
- Vérifié : 415 passed (baseline 391), `just lint` propre, `just e2e-summary` 20/20 en 135 s.
