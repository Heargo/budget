# Lecture de la sauvegarde de l'ancienne app

Status: resolved
Type: task
Blocked by: aucun
UI: non

Spec: `../spec.md` (Le format, Lecture)

## À faire

- `test/fixtures/legacy/build_sample.py` (bibliothèque standard seulement) : génère `sample.mmbackup`, une sauvegarde synthétique (en-tête de 8 octets `0x08`, zip, `backup_meta`, `MyFinance.db` avec les tables du spec). Elle contient : le compte `main` à titre vide, un livret (`piggy_bank`), un compte inactif sans opération ; des dépenses, des revenus, un virement à `toAmount` null ; une ligne `isRemoved = 1` ; un lien `sync_link` supprimé ; une opération sans catégorie ; une opération en USD ; une catégorie avec `limitAmount` ; un `reminding` de chaque type. Données inventées uniquement.
- Modèle du domaine `LegacyBackup` (`lib/domain/import/`) et lecteur `readLegacyBackup(List<int> bytes)` dans `lib/data/import/` (zip après l'en-tête, contrôle de `backup_meta`, SQLite via un fichier temporaire supprimé ensuite).
- Erreur typée pour un fichier qui n'est pas une sauvegarde (pas de zip, pas de `MyFinance.db`, version inconnue).
- Fonction de détection `detectImportFormat(bytes)` → `xlsx` | `legacyBackup` | `unknown`.

## Critères d'acceptation

- [ ] Sur `sample.mmbackup` : nombres exacts de comptes, catégories, opérations, virements et paiements réguliers ; la ligne supprimée et le lien supprimé sont ignorés.
- [ ] Le compte `main` s'appelle « Principal ».
- [ ] Le virement à `toAmount` null a le même montant des deux côtés.
- [ ] L'opération USD est dans les erreurs, avec sa référence.
- [ ] Le même zip sans en-tête est lu aussi.
- [ ] Un `.xlsx`, un fichier texte, un zip sans base : `detectImportFormat` répond juste ; `readLegacyBackup` lève l'erreur typée.
- [ ] Aucun fichier temporaire ne reste après lecture, même en erreur.

## Baseline

`just test-summary` : All tests passed (469).

## Seams

- **Lecteur de `lib/data/import/`** `readLegacyBackup(List<int> bytes) → LegacyBackup` (modèle de `lib/domain/import/`), testé sur la fixture synthétique `test/fixtures/legacy/sample.mmbackup` (générée par `build_sample.py`, versionnée avec son script) et sur des variantes construites dans le test (zip sans en-tête, zip sans base, version inconnue, fichier texte) : comptes, catégories, opérations, virements, paiements réguliers, erreurs, lignes et liens supprimés ignorés, `main` → « Principal », `toAmount` null, aucun fichier temporaire restant (y compris en erreur). Attrape chaque règle de lecture ; rate la vraie sauvegarde de l'utilisateur (absente du dépôt).
- **Fonction de détection** `detectImportFormat(List<int> bytes)` → `xlsx` | `legacyBackup` | `unknown`, testée sur `sample.xlsx`, `sample.mmbackup` et des octets quelconques. Attrape une confusion de formats ; rate l'UI.

La fixture reprend la structure réelle du spec (en-tête de 8 octets `0x08`, zip, `backup_meta` `{"version":1,…}`, `MyFinance.db` avec les tables et colonnes listées, y compris des tables ignorées comme `user_profile` avec des valeurs inventées).

## Red

- Fichiers de test : `test/data/import/legacy_backup_reader_test.dart`, `test/domain/import/import_format_test.dart` ; fixture `test/fixtures/legacy/sample.mmbackup` générée par `python3 -I test/fixtures/legacy/build_sample.py` (déjà produite et versionnée).
- Lancer : `timeout 150 flutter test test/data/import/legacy_backup_reader_test.dart` et `timeout 150 flutter test test/domain/import/import_format_test.dart`
- En échec : 2 fichiers, tous leurs tests (la compilation échoue : symboles absents).
  - `legacy_backup_reader_test.dart` (23 tests) — `package:budget/data/import/legacy_backup_reader.dart`, `package:budget/domain/import/legacy_backup.dart` n'existent pas.
  - `import_format_test.dart` (6 tests) — `package:budget/domain/import/import_format.dart` n'existe pas.
- Contrat public attendu pour le green :
  - `lib/domain/import/legacy_backup.dart` (réutilise `ImportRowError` de `spreadsheet_parser.dart`, `ref`/`reason`) :
    - `LegacyBackup { List<LegacyAccount> accounts, List<LegacyCategory> categories, List<LegacyEntry> entries, List<LegacyTransfer> transfers, List<LegacyScheduled> scheduled, List<ImportRowError> errors }`
    - `LegacyAccount { String uid, String name ('Principal' pour `main`), int colorArgb, int balance (centimes), bool isSavings (icône piggy_bank), bool isActive, bool isArchived, String icon }`. Tous les comptes non supprimés sont retournés, y compris l'inactif (le filtrage « sans opération » est pour plus tard).
    - `LegacyCategory { String uid, String name, bool isIncome, String icon, int colorArgb, int? monthlyLimit (null si 0), bool isArchived }`
    - `LegacyEntry { String id ('imp-mm-<uid>'), DateTime date, String accountUid, String? categoryUid, int amount (signé), String comment }`
    - `LegacyTransfer { String id ('imp-mm-<uid>'), DateTime date, String fromAccountUid, String toAccountUid, int fromAmount, int toAmount (= fromAmount si null), String comment }`
    - `enum LegacyPeriod { day, week, month, quarter, year }`
    - `LegacyScheduled { String id ('imp-mm-<uid>'), String label (text, sinon title), int amount (signé), LegacyPeriod period, DateTime start, DateTime? end, bool enabled, String? accountUid, String? categoryUid }`
    - `LegacyBackupFormatError implements Exception` (avec `message`).
    - Erreur de ligne USD : `ImportRowError('transaction:<uid>', raison non vide)`.
  - `lib/data/import/legacy_backup_reader.dart` : `LegacyBackup readLegacyBackup(List<int> bytes, {Directory? tempDirectory})` synchrone (le test enveloppe dans `Future.value`, donc un `Future` serait aussi accepté pour les cas de succès, mais les cas d'erreur utilisent `() => readLegacyBackup(...)` avec `throwsA` : garder synchrone). `tempDirectory` défaut `Directory.systemTemp` ; le fichier temporaire est supprimé en succès comme en erreur. Lève `LegacyBackupFormatError` pour : pas de zip, pas de `MyFinance.db`, pas de `backup_meta`, version ≠ 1, base illisible.
  - `lib/domain/import/import_format.dart` : `enum ImportFormat { xlsx, legacyBackup, unknown }` et `ImportFormat detectImportFormat(List<int> bytes)` (xlsx reconnu comme E03 ; sauvegarde = zip, avec ou sans en-tête, contenant `MyFinance.db` ; sinon unknown, sans lever).
  - Déclarer `sqlite3` dans `pubspec.yaml`.

## Green

- Fichiers : `lib/domain/import/legacy_backup.dart`, `lib/domain/import/import_format.dart`, `lib/data/import/legacy_backup_reader.dart`, `pubspec.yaml`, `pubspec.lock` (sqlite3 déclaré).
- Changement : modèle `LegacyBackup` et erreur typée ; `detectImportFormat` et `decodeZipFromSignature` (zip après la première signature `PK`, avec rattrapage du décalage d'offsets) dans le domaine ; `readLegacyBackup` (fichier temporaire supprimé dans un `finally`, SQLite en lecture seule, lignes et liens supprimés ignorés, USD en erreur).
- Suite : 495 réussis / 3 échoués (baseline 469 tous verts) ; 26 des 29 tests rouges passent ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : 3 tests restent rouges à cause de la fixture, pas du code : « zip without backup_meta », « unknown version », « none remain after a failed read ». Leur helper `_sampleFile` décode `sample.mmbackup.sublist(8)` avec `ZipDecoder` et obtient une archive vide (`findFile(...)!` lève). `build_sample.py` écrit le zip après l'en-tête avec des offsets absolus (le répertoire central pointe 8 octets trop loin une fois l'en-tête retiré) : Python le tolère, pas `archive` 4.7.1. Correction à faire côté fixture (zip construit dans un `BytesIO` puis précédé de l'en-tête, puis régénérer `sample.mmbackup`) ; le lecteur gère déjà les deux formes.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/domain/import/import_format.dart:1 — le domaine importe `package:archive`, hors de la liste des dépendances permises par rules.md (précédent : spreadsheet_parser.dart, et l'architecture_test passe) — officialiser `archive` dans les règles, ou déplacer le décodage zip dans `lib/data/`.
  - lib/domain/import/import_format.dart:14-27 — le rattrapage des offsets (`_missingPrefix`, zip à offsets absolus de la vraie sauvegarde) n'est plus couvert : la fixture régénérée a des offsets relatifs — ajouter un test avec un zip aux offsets décalés construit dans le test.
  - lib/data/import/legacy_backup_reader.dart:117-215 — branches d'erreur non testées (devise de virement, compte ou lien manquant, période inconnue) ; une date ou colonne mal formée lève un TypeError/FormatException non typé au lieu de LegacyBackupFormatError.
  - lib/data/import/legacy_backup_reader.dart:57 — `_read` fait ~170 lignes (une fonction par table serait plus lisible).

## Answer

Modèle du domaine `LegacyBackup` (`lib/domain/import/legacy_backup.dart` : comptes, catégories, opérations, virements, paiements réguliers, erreurs ; `LegacyBackupFormatError`), `detectImportFormat` (`lib/domain/import/import_format.dart` : xlsx, sauvegarde même précédée d'un en-tête, inconnu) et lecteur `readLegacyBackup` (`lib/data/import/legacy_backup_reader.dart` : zip après la première signature `PK`, contrôle de `backup_meta`, SQLite en lecture seule via un fichier temporaire supprimé dans un `finally`, lignes et liens supprimés ignorés, `main` → « Principal », `toAmount` / `toCurrencyCode` null → valeurs de départ, non-EUR en erreur). `sqlite3` déclaré dans `pubspec.yaml`. Fixture synthétique `test/fixtures/legacy/sample.mmbackup` générée par `build_sample.py` (offsets relatifs au début du zip, comme la vraie sauvegarde). Vérifié : 29 tests, `just test-summary` 498 verts, lint propre ; hors dépôt, la vraie sauvegarde de l'utilisateur se lit sans erreur (1 647 opérations, 86 virements, 20 paiements réguliers). Les tables `user*` et `sync_*` (hors `sync_link`) ne sont jamais lues.
