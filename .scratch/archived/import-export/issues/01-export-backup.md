# Exporter une sauvegarde

Status: resolved
Type: task
Blocked by: R01, M01
UI: oui

Spec: `../spec.md`, ADR 0007

## À faire

- Sérialisation de toutes les données vers le JSON de l'ADR 0007 (version 1) : `BackupCodec.encode(BackupData) → String` pur dans `lib/domain/backup/`, lecture de toutes les tables par un cas d'usage `exportBackup` dans `lib/application/backup.dart`.
- Frontière `FileGateway` (`pickFile`, `saveFile`) + `fileGatewayProvider` ; implémentation Android par le sélecteur de documents du système ; `FakeFileGateway` dans `test/helpers/`. Ajouter la frontière à la liste « Frontières mockées » de `docs/dev/rules.md`.
- Réglages : section **Données** sous « Synchronisation », trois lignes (Exporter une sauvegarde, Restaurer une sauvegarde, Importer un tableur) ; seule la première est active dans ce ticket, les deux autres ouvrent leur feuille en E02 et E04.
- Feuille « Exporter une sauvegarde » (maquette) : nom du fichier `budget-2026-11-27.json`, compteurs (comptes, catégories, opérations, paiements programmés, règles apprises), aperçu des premières lignes du JSON, mention « Sans les secrets bancaires », bouton « Enregistrer le fichier » → `saveFile` → message « Sauvegarde enregistrée ».
- Fixture contrat `test/fixtures/backup/v1.json` = export de `DemoData` au `Clock` figé.

## Critères d'acceptation

- [x] Export de `DemoData` identique octet pour octet à `test/fixtures/backup/v1.json`.
- [x] Le JSON est indenté, montants en centimes (`amountCents`), dates `AAAA-MM-JJ`, énumérations en texte.
- [x] Aucune clé ni valeur issue du stockage sécurisé dans le fichier (test avec un faux stockage sécurisé rempli).
- [x] Feuille : compteurs de la démo, « Enregistrer le fichier » appelle `saveFile` avec `budget-2026-11-27.json` et `application/json`.
- [x] Sélecteur annulé (`saveFile` → `false`) : aucun message de succès.
- [x] E2E : Réglages → Exporter une sauvegarde → Enregistrer → « Sauvegarde enregistrée » (`FakeFileGateway`).

## Baseline

`just test-summary` (develop, après E03) : 364 passed, 0 failed. `just e2e-summary` : 17 passed.

## Seams

- **Cas d'usage `exportBackup`** (`lib/application/backup.dart`) dans un `ProviderContainer` (base `DemoData` en mémoire, `Clock` fixe au 2026-11-27, faux stockage sécurisé rempli de valeurs repérables), avec `BackupCodec.encode` (`lib/domain/backup/`) : attrape l'égalité octet pour octet avec le contrat `test/fixtures/backup/v1.json`, l'indentation, les centimes `…Cents`, les dates `AAAA-MM-JJ`, les énumérations en texte, l'absence de toute valeur du stockage sécurisé ; rate l'UI. Le contrat `v1.json` est écrit à partir de l'ADR 0007 et de `DemoData`, pas recopié depuis la sortie du code.
- **Réglages → section Données → feuille « Exporter une sauvegarde »** en test widget (`pumpApp`, démo, `FakeFileGateway` en override de `fileGatewayProvider`) : attrape les trois lignes de la section, les compteurs, le nom `budget-2026-11-27.json`, l'appel à `saveFile` avec `application/json`, le message « Sauvegarde enregistrée », et aucun message quand `saveFile` rend `false` ; rate le sélecteur Android réel.
- **E2E `integration_test/export_backup_test.dart`** : Réglages → Exporter une sauvegarde → Enregistrer → « Sauvegarde enregistrée » (`FakeFileGateway`).

## Red

- Fichiers de test : `test/fixtures/backup/v1.json`, `test/helpers/fake_file_gateway.dart`, `test/application/export_backup_test.dart`, `test/ui/screens/settings/export_backup_test.dart`, `integration_test/export_backup_test.dart`
- Lancer : `flutter test test/application/export_backup_test.dart test/ui/screens/settings/export_backup_test.dart` ; `just e2e-file export_backup`
- En échec : 8 tests, une ligne chacun (tous à la compilation : symboles absents)
  - export_backup_test (application) × 3 : octet pour octet / indentation, centimes, dates / aucun secret — `lib/application/backup.dart` (`exportBackup`) et `lib/domain/backup/backup_codec.dart` (`BackupCodec`) n'existent pas
  - settings/export_backup_test (widget) × 4 : section Données / feuille (nom, compteurs, mention) / `saveFile` + message / sélecteur annulé — `lib/domain/file_gateway.dart` (`FileGateway`, `PickedFile`) et `fileGatewayProvider` absents, lignes et feuille absentes
  - integration_test/export_backup_test × 1 : parcours Réglages → Exporter → Enregistrer — même symbole `fileGatewayProvider` absent
- Contrat posé par les tests (à suivre au green) :
  - `exportBackup(Ref) → Future<BackupData>` (appelé avec `container.read(useCaseRefProvider)`), `BackupCodec.encode(BackupData) → String` ; `app` = `"0.1.0"` (pubspec).
  - `FileGateway` et `PickedFile` (`name`, `bytes`) dans `lib/domain/file_gateway.dart` : `Future<bool> saveFile({required String suggestedName, required List<int> bytes, required String mimeType})`, `Future<PickedFile?> pickFile({required List<String> extensions})` ; `fileGatewayProvider` (`Provider<FileGateway>`) dans `lib/application/providers.dart`.
  - Sortie = `JsonEncoder.withIndent('  ')`, sans retour à la ligne final ; sections triées par id (`pattern` pour les règles) ; `exportedAt` formaté à la main avec décalage (`+00:00` pour un `Clock` UTC, le test fige `DateTime.utc(2026,11,27,10)` pour ne pas dépendre du fuseau) ; fin de récurrence `until` = `{"kind":"until","date":"AAAA-MM-JJ"}`, `count` = `{"kind":"count","count":n}` (non couvert par la démo).
  - UI : clés `settings.data.export|restore|import`, `backup.count.accounts|categories|transactions|scheduledPayments|rules` (le `Text` du nombre est dedans), `Text` « Enregistrer le fichier », aperçu contenant `"format": "budget-backup"`.

## Green

- Fichiers : `lib/application/backup.dart`, `lib/domain/backup/backup_codec.dart`, `lib/domain/file_gateway.dart`, `lib/data/files/system_file_gateway.dart`, `lib/application/providers.dart` (`fileGatewayProvider`), `lib/ui/screens/settings/export_backup_sheet.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/l10n/app_{fr,en}.arb` (+ généré), `pubspec.yaml` (`file_picker`)
- Changement : `exportBackup` lit les 10 tables (sections triées par id, dates locales `AAAA-MM-JJ`, `exportedAt` avec décalage) vers `BackupData`, que `BackupCodec.encode` écrit en JSON indenté ; section Données (3 lignes, seule l'export est active) et feuille d'export (nom, compteurs, aperçu 12 lignes, mention, « Enregistrer le fichier » → `saveFile`, message seulement si enregistré) ; `SystemFileGateway` sur `file_picker`. `FileGateway` figurait déjà dans « Frontières mockées » de `rules.md`.
- Suite : 371 réussis, 0 échoué (baseline 364 + 7 nouveaux) ; `just e2e-file export_backup` passe ; aucun fichier de test modifié.
- Questions ouvertes : `just lint` n'est pas propre à cause du test rouge (non modifiable) `test/ui/screens/settings/export_backup_test.dart:2` : import inutilisé `flutter_riverpod` (`unused_import`) ; à corriger côté test. Contrat `v1.json` conforme à l'ADR et à `DemoData`, aucun écart.

## Review

Verdict : ship. Must fix : aucun. Tous les champs des 10 tables sont exportés (comparés à `database.dart`) ; l'export ne lit que Drift, jamais le stockage sécurisé (ADR 0004, 0007). Reportés dans le ticket E02 : `startDate` non exporté pour un paiement matérialisé, `candidateIds` vide → `['']`. Autres Consider dans `.scratch/FOLLOWUPS.md`.

## Answer

- Domaine : `BackupCodec.encode` (`lib/domain/backup/backup_codec.dart`, JSON indenté 2 espaces) ; frontière `FileGateway` + `PickedFile` (`lib/domain/file_gateway.dart`).
- Application : `exportBackup` (`lib/application/backup.dart`) lit les 10 tables, sections triées par id, dates `AAAA-MM-JJ` locales, `exportedAt` ISO 8601 avec décalage, `app` = version du pubspec ; `fileGatewayProvider`.
- Données : `SystemFileGateway` (`lib/data/files/system_file_gateway.dart`, `file_picker`) : sélecteur de documents Android, annulation → `false` / `null`.
- UI : section « Données » des Réglages (Exporter / Restaurer / Importer ; seule l'export est active), feuille d'export (nom `budget-AAAA-MM-JJ.json`, compteurs, aperçu, « Sans les secrets bancaires », « Enregistrer le fichier », « Sauvegarde enregistrée » seulement si enregistré).
- Contrat : `test/fixtures/backup/v1.json`, écrit à la main depuis l'ADR 0007 et `DemoData` ; l'export de la démo lui est identique octet pour octet.
- Limite : le test « aucun secret » ne peut pas encore lire un vrai stockage sécurisé (il arrive en B01).
- Orchestrateur : import inutilisé retiré d'un test rouge ; `FileGateway` réalignée sur le spec (domaine, `suggestedName`/`extensions`) avant le green.
- Vérifié : 371 passed (baseline 364), `just lint` propre, `just e2e-summary` 18/18 en 156 s.
