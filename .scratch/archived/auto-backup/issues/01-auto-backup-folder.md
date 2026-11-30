# Sauvegarde automatique dans un dossier du téléphone

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md`, ADR 0007.

## À faire

- Domaine : règle pure « sauvegarde due ? » (fréquence, date de la dernière réussite, `today`) et choix des fichiers à supprimer pour la rétention (10, motif `budget-auto-AAAA-MM-JJ.json` seulement).
- Frontière `BackupDestination` + `backupDestinationProvider` ; implémentation Android « dossier » par le Storage Access Framework (`ACTION_OPEN_DOCUMENT_TREE`, permission persistante, écriture, liste, suppression) ; `FakeBackupDestination` dans `test/helpers/`. Ajout à « Frontières mockées » de `docs/dev/rules.md`.
- Réglages persistés : fréquence, destination (URI du dossier et nom affiché), dernière réussite, dernier échec et nombre d'échecs de suite. Sauvegarde JSON : fréquence et dernière réussite exportées et restaurées ; URI non exportée.
- Cas d'usage `runAutoBackup` : si due, `exportBackup` → écrire `budget-auto-AAAA-MM-JJ.json` (remplace celui du jour) → rétention → enregistrer la réussite ; en cas d'erreur, enregistrer l'échec, journaliser (J01), toast d'avertissement.
- Lancement : appel après le premier écran et après la synchro au lancement (B05) si elle tourne, et au retour au premier plan ; jamais deux en même temps ; l'interface n'attend pas.
- Réglages › Données : ligne `settings.autoBackup` et sa feuille (fréquence, destination dossier, dernière sauvegarde, « Sauvegarder maintenant », mention). Libellés fr / en.
- Vérifier sur le téléphone si le sélecteur de dossiers propose Google Drive ou Proton Drive ; noter le résultat dans `## Answer

- Réglage « Sauvegarde automatique » (Réglages › Données, `settings.autoBackup`) : Désactivée / Chaque jour / Chaque semaine, dossier du téléphone choisi une fois, « Sauvegarder maintenant », dernière sauvegarde ou dernier échec et sa raison.
- Règles pures (`lib/domain/backup/auto_backup.dart`) : sauvegarde due (jour civil, J+7), nom `budget-auto-AAAA-MM-JJ.json`, rétention des 10 dernières ; seuls les fichiers de ce motif peuvent être supprimés (vérifié aussi côté Kotlin et dossier local).
- `runAutoBackup` / `backupNow` / `launchAutoBackupProvider` : au lancement et au retour au premier plan, sans bloquer l'interface, une seule à la fois ; après la synchro au lancement seulement si elle est déjà en cours ; échec enregistré (raison, échecs de suite), journalisé, toast d'avertissement ; ne lève jamais.
- Destination : `BackupDestination` (frontière ajoutée à `docs/dev/rules.md`), Android par le Storage Access Framework (`MethodChannel` `dev.budget/backup_folder`, permission persistante), Linux par un dossier local.
- Sauvegarde JSON : fréquence et dernière réussite exportées et restaurées ; URI, nom du dossier et échecs exclus.
- Tests corrigés par l'orchestrateur : texte de l'accueil (« Dépenses du mois »), import inutile.
- Vérifié : 37 tests V01 verts ; suite complète (green) 1278 + 1 corrigé + instable connu ; `just lint` propre ; `just e2e-file auto_backup` vert. **Non vérifié** : compilation Android (`just apk`) et essai sur le téléphone, dont la question Google Drive / Proton Drive dans le sélecteur de dossier.
