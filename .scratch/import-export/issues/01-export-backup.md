# Exporter une sauvegarde

Status: ready-for-agent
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

- [ ] Export de `DemoData` identique octet pour octet à `test/fixtures/backup/v1.json`.
- [ ] Le JSON est indenté, montants en centimes (`amountCents`), dates `AAAA-MM-JJ`, énumérations en texte.
- [ ] Aucune clé ni valeur issue du stockage sécurisé dans le fichier (test avec un faux stockage sécurisé rempli).
- [ ] Feuille : compteurs de la démo, « Enregistrer le fichier » appelle `saveFile` avec `budget-2026-11-27.json` et `application/json`.
- [ ] Sélecteur annulé (`saveFile` → `false`) : aucun message de succès.
- [ ] E2E : Réglages → Exporter une sauvegarde → Enregistrer → « Sauvegarde enregistrée » (`FakeFileGateway`).
