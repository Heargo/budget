# Paiements réguliers de l'ancienne app

Status: resolved
Type: task
Blocked by: L02, A02
UI: oui

Spec: `../spec.md` (Paiements réguliers)

## À faire

- `reminding` de type `regularPayments` → paiements programmés (M02) : libellé, montant signé, périodicité (`Quarter` = tous les 3 mois), début, fin, compte, catégorie.
- Aperçu : « N paiements réguliers », avec un interrupteur pour les désactivés (`enabled = 0`, non importés par défaut).
- Pas de doublon : id `imp-mm-<uid>` ; réimporter ne recrée pas un paiement déjà importé.
- Pas de matérialisation des échéances passées.

## Critères d'acceptation

- [ ] Un paiement mensuel de la fixture apparaît dans Comptes › Paiements programmés du bon compte, avec la bonne prochaine échéance.
- [ ] Un paiement trimestriel tombe tous les 3 mois ; un paiement avec `endDate` s'arrête après.
- [ ] Un paiement désactivé n'est importé que si l'interrupteur est actif.
- [ ] Aucune opération passée n'est créée par l'import des paiements.
- [ ] La prévision du solde (P03) tient compte des paiements importés.

## Baseline

`just test-summary` : All tests passed (524).

## Seams

- **Cas d'usage `previewLegacyImport` / `applyLegacyImport`** (`lib/application/import.dart`) dans un `ProviderContainer` (Drift en mémoire `DemoData`, `Clock` fixe), sur `sample.mmbackup` : les `regularPayments` deviennent des paiements programmés (libellé, montant signé, périodicité dont `Quarter` = tous les 3 mois, début, fin, compte et catégorie après correspondance), ids `imp-mm-<uid>`, second import sans doublon, désactivés importés seulement avec l'interrupteur, aucune opération créée par les paiements, prochaine échéance juste ; la prévision du solde (P03) en tient compte. Attrape chaque règle ; rate l'UI.
- **Feuille d'import en test widget** (`pumpApp`, `FakeFileGateway`) : « N paiements réguliers », interrupteur des désactivés ; après import, le paiement apparaît dans Comptes › Paiements programmés du bon compte avec sa prochaine échéance. Montants : espaces `intl` (U+202F, U+00A0). Attrape le câblage ; rate l'appareil.
- **E2E** : le test d'import de sauvegarde existant vérifie aussi un paiement programmé importé.

## Red

- Fichiers de test : `test/application/import_legacy_scheduled_test.dart` (nouveau), `test/ui/screens/settings/import_legacy_scheduled_test.dart` (nouveau), `test/ui/screens/settings/import_legacy_backup_test.dart` (ligne d'aperçu : « 1 paiement régulier » au lieu de « 2 paiements réguliers »), `integration_test/import_legacy_backup_test.dart` (apparie « Principal » au compte courant, vérifie la ligne `scheduled.imp-mm-r1`, non lancé). Fixture inchangée (`r1` mensuel actif, `r2` trimestriel désactivé avec `endDate`).
- API et clés attendues :
  - `LegacyImportPreview.scheduledCount({bool includeDisabled = false})` : nombre de paiements à importer (1 par défaut, 2 avec `includeDisabled`). `preview.scheduled` reste le total (2).
  - `LegacyImportChoices.includeDisabledScheduled` (bool, défaut false).
  - `applyLegacyImport` écrit les `ScheduledPayment` : id `imp-mm-<uid>`, `label`, `amount` signé, `kind` = `bill` (dépense) ou `income` (revenu), `Recurrence` (mois : `Interval(1, month)`, `Quarter` : `Interval(3, month)`, `Day`/`Week`/`Year` idem), `end` = `until(endDate)` ou `never`, `accountId`/`categoryId` après correspondance, `materializedThrough` réglé pour que `nextDue` soit la première échéance après aujourd'hui (aucune opération passée, même après `launchMaterializationProvider`). Un id déjà présent n'est pas recréé. `ImportResult.imported` ne compte que les opérations (7).
  - UI : la ligne `import.scheduled` affiche `importScheduled(scheduledCount(includeDisabled: switch))` ; interrupteur `Key('import.includeDisabled')`, libellé « Importer les paiements désactivés » (fr + en), affiché s'il existe des paiements désactivés.
- Lancer : `timeout 150 /opt/flutter/bin/flutter test test/application/import_legacy_scheduled_test.dart test/ui/screens/settings/import_legacy_scheduled_test.dart test/ui/screens/settings/import_legacy_backup_test.dart` ; E2E : `just e2e-file import_legacy_backup_test.dart` (non lancé).
- En échec : 15 tests
  - application (10 tests, un fichier) — erreur de compilation : `scheduledCount` et `includeDisabledScheduled` n'existent pas.
  - UI scheduled (5) — pas de « 1 paiement régulier », pas d'interrupteur `import.includeDisabled`, aucun paiement importé, ligne `scheduled.imp-mm-r1` absente.
  - `import_legacy_backup_test.dart` « a backup opens the backup preview… » — la ligne affiche encore « 2 paiements réguliers ».

## Green

- Fichiers : `lib/application/import.dart`, `lib/ui/screens/settings/import_spreadsheet_sheet.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ `lib/l10n/app_localizations*.dart` régénérés)
- Changement : `LegacyImportPreview.scheduledCount` / `hasDisabledScheduled`, `LegacyImportChoices.includeDisabledScheduled`. `applyLegacyImport` écrit les `ScheduledPayment` (id `imp-mm-<uid>`, bill/income selon le signe, Day/Week/Month = 1, Quarter = 3 mois, Year = 12 mois, `until(endDate)` ou `never`, compte et catégorie après correspondance, `materializedThrough` = aujourd'hui) ; un id déjà présent est ignoré. La feuille affiche `importScheduled(scheduledCount(...))` et l'interrupteur `import.includeDisabled` (clé `importIncludeDisabled`, fr + en).
- Suite : 539 réussis / 1 échoué (baseline 524 réussis). Lint propre. Aucun fichier de test modifié.
- Questions ouvertes : le test `test/ui/screens/settings/import_legacy_scheduled_test.dart` « after the import the rent is in Comptes › Programmés… » échoue à la ligne 112 : la constante `_rent` y contient une espace normale (U+0020) avant `€`, alors que l'app (`Money.format`) et les autres tests (`scheduled_payments_test.dart`) utilisent U+00A0, comme le dit le commentaire du test. À corriger côté test (U+00A0) ; je n'y ai pas touché.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/application/import.dart:~685 — `applyLegacyImport` grossit (comptes, catégories, opérations, virements, paiements) : extraire l'écriture des paiements dans une fonction privée `_importScheduled(...)`.
  - lib/application/import.dart:~693 — `final id = s.id;` ne sert qu'une fois ; utiliser `s.id` directement.
  - lib/application/import.dart:~696 — un paiement dont le compte n'a pas été importé est ignoré sans trace ; acceptable, mais pas compté ni signalé.
  - integration_test/import_legacy_backup_test.dart — E2E non lancé (la ligne `scheduled.imp-mm-r1` n'a pas été exécutée) ; à passer avant de clore.

## Answer

`applyLegacyImport` écrit les paiements réguliers (`regularPayments`) en paiements programmés : id `imp-mm-<uid>`, libellé (`text`, sinon `title`), montant signé (prélèvement / revenu), périodicité `Day` / `Week` / `Month` (1 période), `Quarter` (3 mois), `Year` (12 mois), fin `until(endDate)` ou jamais, compte et catégorie après correspondance ; `materializedThrough` = aujourd'hui, donc prochaine échéance juste et aucune opération passée. Les désactivés ne s'importent qu'avec l'interrupteur `import.includeDisabled` (« Importer les paiements désactivés ») ; un id déjà présent n'est pas recréé ; un paiement sans compte importé est ignoré. Aperçu : `scheduledCount(includeDisabled:)`. Vérifié : 15 tests (dont prévision du solde P03), `just test-summary` 540 verts, lint propre, `just e2e-summary` 26 verts ; hors dépôt sur la vraie sauvegarde : 17 paiements actifs (20 avec les désactivés), échéances cohérentes.
