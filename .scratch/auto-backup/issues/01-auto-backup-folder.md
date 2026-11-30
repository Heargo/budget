# Sauvegarde automatique dans un dossier du téléphone

Status: claimed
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
- Vérifier sur le téléphone si le sélecteur de dossiers propose Google Drive ou Proton Drive ; noter le résultat dans `## Answer`.

## Critères d'acceptation

- [ ] Règle « due » : désactivée ⇒ jamais ; chaque jour ⇒ due si aucune réussite aujourd'hui (une réussite hier à 23:59 ⇒ due aujourd'hui) ; chaque semaine ⇒ due à J+7, pas à J+6 ; jamais sauvegardé ⇒ due.
- [ ] Rétention : 12 fichiers `budget-auto-*` ⇒ les 2 plus anciens supprimés ; `budget-2026-11-27.json` et `notes.txt` jamais touchés.
- [ ] `runAutoBackup` (`FakeBackupDestination`, `Clock` fixe, `DemoData`) : écrit `budget-auto-2026-11-27.json`, au contenu identique à `exportBackup` ; un second lancement le même jour n'écrit rien ; « Sauvegarder maintenant » réécrit le fichier du jour.
- [ ] Échec d'écriture : dernière réussite inchangée, échec et raison enregistrés, entrée de journal, toast « Sauvegarde automatique impossible… » ; au lancement suivant, nouvel essai.
- [ ] Le premier écran s'affiche sans attendre la sauvegarde (la destination factice bloque : l'accueil est quand même affiché).
- [ ] Feuille : choisir « Chaque semaine » sans dossier ouvre le choix du dossier ; annuler laisse « Désactivée ». Avec dossier : sous-titre « Chaque semaine · <dossier> · dernière … ».
- [ ] Les réglages survivent au redémarrage ; la sauvegarde JSON restaurée garde fréquence et dernière réussite, pas le dossier.
- [ ] E2E : activer Chaque jour avec un dossier (fake), relancer l'app, le fichier du jour est écrit.

## Baseline

`flutter test` : 1242 tests, All tests passed! (après C07). E2E : 52, verts après correction de 2 libellés.

## Seams

- **Règles pures et cas d'usage** : `isAutoBackupDue` et `backupFilesToDelete` (`lib/domain/backup/`, Dart pur, `today` en paramètre), puis `runAutoBackup` / `backupNow` (`lib/application/`) dans un `ProviderContainer` (base Drift `DemoData` en mémoire, `Clock` fixe, `FakeBackupDestination` en override de `backupDestinationProvider`, faux journal J01) : attrape la règle « due », la rétention, le fichier écrit (nom, contenu = `exportBackup`), le remplacement du jour, l'échec enregistré et journalisé, la persistance des réglages et la sauvegarde JSON restaurée (fréquence et dernière réussite, pas le dossier) ; rate l'UI et le vrai SAF.
- **Réglages › Données en test widget** (`pumpApp`, `DemoData`, `FakeBackupDestination`) par `Key('settings.autoBackup')` et les textes de la feuille : attrape sous-titre, choix de fréquence, choix du dossier (annulé ⇒ Désactivée), « Sauvegarder maintenant » et son toast, toast d'avertissement en cas d'échec, premier écran affiché sans attendre une destination bloquée ; rate le vrai SAF.
- **E2E `integration_test/auto_backup_test.dart`** : activer Chaque jour avec un dossier (fake), relancer l'app, le fichier du jour est écrit.

## Red

## Green

## Review

## Answer
