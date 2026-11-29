# Sauvegarde automatique sur Google Drive

Status: ready-for-human
Type: task
Blocked by: V01
UI: oui

Spec : `../spec.md` (Destinations, Google Drive).

## Prérequis humain (avant le développement)

- Projet Google Cloud : API Google Drive activée, écran de consentement OAuth (portée `drive.file`), client OAuth **Android** (nom de paquet de l'app, empreinte SHA-1 de la clé qui signe l'APK ; une par clé : debug du workflow APK et clé de release).
- Noter l'identifiant du client dans `docs/dev/rules.md` (pas un secret) et passer le ticket en `ready-for-agent`.

## À faire

- Implémentation `BackupDestination` « Google Drive » : connexion `google_sign_in` (portée `drive.file`), création ou réutilisation du dossier « Budget », écriture (`files.create` / `files.update` pour le fichier du jour), liste et suppression des `budget-auto-*.json` de ce dossier, via le client HTTP injecté (testable avec `MockClient`).
- Feuille de la sauvegarde automatique : destination « Google Drive » : compte connecté, nom du dossier, « Se connecter » / « Se déconnecter » (révocation).
- Erreurs : pas de réseau ⇒ échec « Pas de connexion », nouvel essai au lancement suivant ; jeton révoqué ⇒ « Reconnectez Google Drive ».
- Politique de confidentialité (`docs/privacy/`) : la sauvegarde part vers Google Drive seulement si l'utilisateur choisit cette destination.
- Ajouter le client HTTP Google à « Frontières mockées ».

## Critères d'acceptation

- [ ] Avec `MockClient` : première sauvegarde ⇒ création du dossier « Budget » puis du fichier ; le même jour ⇒ mise à jour du fichier existant ; 11e fichier ⇒ suppression du plus ancien `budget-auto-*` seulement.
- [ ] Réponse 401 ⇒ échec « Reconnectez Google Drive », dernière réussite inchangée ; réseau absent ⇒ « Pas de connexion ».
- [ ] « Se déconnecter » révoque l'accès et repasse la sauvegarde en « Désactivée ».
- [ ] Vérifié sur le téléphone : le fichier apparaît dans Drive › Budget.

## Baseline

## Seams

## Red

## Green

## Review

## Answer
