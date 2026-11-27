# Restaurer une sauvegarde

Status: resolved
Type: task
Blocked by: E01
UI: oui

Spec: `../spec.md`, ADR 0007

## À faire

- `BackupCodec.decode(String) → BackupData` : vérifie `format`, `version` (refuse une version plus récente, migre les plus anciennes), types et références (compte, catégorie, paiement programmé existants ; virements complets). Erreurs typées (`BackupError`) avec un message lisible.
- Cas d'usage `restoreBackup(BackupData)` : vide puis réécrit toutes les tables dans **une** transaction Drift ; invalide les providers (accueil, comptes, stats, synchro, palette).
- Feuille « Restaurer une sauvegarde » (maquette) : `pickFile(['json'])`, résumé du fichier (date d'export, compteurs), carte d'avertissement « Remplace les données actuelles (N opérations) », boutons « Restaurer » / « Annuler ». Fichier invalide → message d'erreur dans la feuille, rien n'est restauré.
- Après restauration : message « Sauvegarde restaurée », retour à l'accueil.

## Critères d'acceptation

- [x] Aller-retour : export puis restauration sur une base vide redonne les mêmes données (comparaison table par table).
- [x] `test/fixtures/backup/v1.json` se relit sans erreur.
- [x] `version: 2` (future) → erreur « Sauvegarde d'une version plus récente de l'app », base inchangée.
- [x] Opération pointant un compte absent → erreur, base inchangée (aucune écriture partielle).
- [x] Feuille : avertissement avec le nombre d'opérations actuelles ; « Annuler » ne touche à rien.
- [x] E2E : restaurer une sauvegarde de 2 opérations → l'accueil ne montre plus que ces 2 opérations.

## Comments

- (review E01, 2026-11-27) À couvrir par un test d'aller-retour export → restauration → export identique :
  - paiement programmé matérialisé : l'export écrit `start` = `anchorDate ?? startDate` (`lib/application/backup.dart` ~l. 119) ; si `anchorDate` est non nul, `startDate` (prochaine échéance) n'est pas exporté. La restauration doit le recalculer depuis `materializedThrough`, ou l'export doit l'ajouter.
  - `reconciliationItems.candidateIds` exporté par `split(',')` : une chaîne vide donne `['']` ; la restauration doit refaire le `join` à l'identique.

## Baseline

`just test-summary` (develop, après E01) : 371 passed, 0 failed. `just e2e-summary` : 18 passed (156 s).

## Seams

- **`BackupCodec.decode` et cas d'usage `restoreBackup`** dans un `ProviderContainer` (base Drift en mémoire, `Clock` fixe) : attrape l'aller-retour export → restauration sur base vide → export identique, sur une base **remplie dans toutes ses tables** (`DemoData` + historique + une synchro `FakeBankSource` avec un item résolu, une règle apprise, une habitude désactivée, un paiement programmé déjà matérialisé), la relecture de `v1.json`, `version: 2` refusée, une opération vers un compte absent refusée, et la base inchangée après chaque refus ; rate l'UI.
- **Réglages → Restaurer une sauvegarde** en test widget (`pumpApp`, démo, `FakeFileGateway` dont `pickResult` rend un fichier) : attrape le résumé (date, compteurs), l'avertissement avec le nombre d'opérations actuelles, « Annuler » sans effet, le message d'erreur pour un fichier invalide, « Sauvegarde restaurée » et le retour à l'accueil ; rate le sélecteur Android réel.
- **E2E `integration_test/restore_backup_test.dart`** : restaurer une sauvegarde de 2 opérations → l'accueil ne montre plus que ces 2 opérations.

## Red

- Fichiers de test : `test/application/restore_backup_test.dart`, `test/ui/screens/settings/restore_backup_test.dart`, `integration_test/restore_backup_test.dart`, helper `test/helpers/backup_fixtures.dart`
- Lancer : `flutter test test/application/restore_backup_test.dart test/ui/screens/settings/restore_backup_test.dart` puis `just e2e-file restore_backup`
- Contrat : `BackupCodec.decode(String) → BackupData`, `restoreBackup(Ref, BackupData)` (`lib/application/backup.dart`) ; erreurs typées sans texte dans `lib/domain/budget_error.dart` : `sealed BackupError` avec `NotABackup`, `NewerVersion`, `MissingReference(what, id)` (test lit `id`), `IncompleteTransfer(transferId)` (+ `InvalidField`, `DuplicateId`, `InvalidDate`, `UnreadableVersion` non testés). Les textes FR de la feuille (« Sauvegarde d'une version plus récente de l'app », fichier invalide) viennent des ARB ; clés `backup.restore.exportedAt`, `backup.restore.error`, `backup.count.*`.
- En échec : le fichier application (14 tests) ne compile pas tant que ces symboles manquent ; widget (6) et E2E (1) dépendent de la feuille.

## Review

Premier passage : fix first, textes d'erreur en français en dur dans le domaine (règle i18n). Tests réécrits sur des erreurs typées (red), `BackupError` rendu `sealed` sans texte et messages dans les ARB (green). Second passage : ship. Vérifié par la review : validation complète avant écriture, une seule transaction, recalcul `startDate`/`anchorDate` fidèle (aller-retour testé). Consider dans `.scratch/FOLLOWUPS.md`.

## Answer

- Domaine : `BackupCodec.decode` (enveloppe, version, types, doublons d'id, références, virements à deux jambes) ; `sealed BackupError` (`NotABackup`, `UnreadableVersion`, `NewerVersion`, `InvalidField`, `DuplicateId`, `MissingReference`, `IncompleteTransfer`, `InvalidDate`).
- Application : `restoreBackup` vide puis réécrit les 10 tables dans une transaction Drift, puis invalide les providers à état dérivé ; `startDate`/`anchorDate` d'un paiement matérialisé recalculés comme le dépôt (export et `v1.json` inchangés) ; `candidateIds` reconstruit à l'identique.
- UI : feuille « Restaurer une sauvegarde » (sélecteur `json`, résumé, avertissement « Remplace les données actuelles (N opérations) », Restaurer / Annuler, erreur traduite par type) ; après restauration, retour à l'accueil et « Sauvegarde restaurée ».
- Vérifié : 391 passed (baseline 371), `just lint` propre, `just e2e-summary` 19/19 en 137 s ; aller-retour export → restauration → export identique sur une base remplie dans toutes les tables.
