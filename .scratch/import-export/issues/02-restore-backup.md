# Restaurer une sauvegarde

Status: ready-for-agent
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

- [ ] Aller-retour : export puis restauration sur une base vide redonne les mêmes données (comparaison table par table).
- [ ] `test/fixtures/backup/v1.json` se relit sans erreur.
- [ ] `version: 2` (future) → erreur « Sauvegarde d'une version plus récente de l'app », base inchangée.
- [ ] Opération pointant un compte absent → erreur, base inchangée (aucune écriture partielle).
- [ ] Feuille : avertissement avec le nombre d'opérations actuelles ; « Annuler » ne touche à rien.
- [ ] E2E : restaurer une sauvegarde de 2 opérations → l'accueil ne montre plus que ces 2 opérations.

## Comments

- (review E01, 2026-11-27) À couvrir par un test d'aller-retour export → restauration → export identique :
  - paiement programmé matérialisé : l'export écrit `start` = `anchorDate ?? startDate` (`lib/application/backup.dart` ~l. 119) ; si `anchorDate` est non nul, `startDate` (prochaine échéance) n'est pas exporté. La restauration doit le recalculer depuis `materializedThrough`, ou l'export doit l'ajouter.
  - `reconciliationItems.candidateIds` exporté par `split(',')` : une chaîne vide donne `['']` ; la restauration doit refaire le `join` à l'identique.
