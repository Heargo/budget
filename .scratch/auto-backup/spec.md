# Spec : sauvegarde automatique (V)

Status: ready-for-agent
Date: 2026-11-29

## But

Retour d'usage : « Faire une sauvegarde automatique de l'application : on choisit tous les jours ou une fois par semaine. La sauvegarde se fait au lancement de l'app, pas en arrière-plan. Dans les réglages, choisir soit un dossier local sur le téléphone, soit un dossier Google Drive ou Proton Drive. »

## Constat (code actuel)

- L'export manuel existe (E01) : `exportBackup` produit le JSON de l'ADR 0007 (sans secrets bancaires), écrit par `FileGateway.saveFile`, qui ouvre à chaque fois le sélecteur de documents du système. Rien n'est automatique.
- La synchro au lancement (B05) donne le modèle : une tâche lancée après le premier écran, sans bloquer l'interface, journalisée (J01).

## Décisions

### Fréquence et moment

- Réglage « Sauvegarde automatique » : **Désactivée** (défaut), **Chaque jour**, **Chaque semaine**.
- Vérifiée **au lancement de l'app** (et au retour au premier plan après minuit, `AppLifecycleState.resumed`), jamais par une tâche en arrière-plan (pas de WorkManager).
- Due quand : Chaque jour ⇒ aucune sauvegarde réussie à la date du jour (`Clock`, jour local) ; Chaque semaine ⇒ la dernière sauvegarde réussie date de 7 jours ou plus. Jamais de sauvegarde ⇒ due.
- Lancée **après le premier écran**, sans bloquer l'interface, après la synchro au lancement si celle-ci tourne (pour sauvegarder des données à jour). Une seule à la fois.
- Succès : silencieux (pas de toast), date et heure enregistrées. Échec : toast d'avertissement (U09) « Sauvegarde automatique impossible : <raison courte> », entrée au journal (J01), et nouvel essai au lancement suivant. Après 3 échecs de suite, la ligne des réglages passe en alerte.

### Contenu et fichiers

- Même contenu que l'export manuel : `exportBackup` (ADR 0007), sans secrets bancaires.
- Nom : `budget-auto-AAAA-MM-JJ.json` ; une deuxième sauvegarde le même jour (« Sauvegarder maintenant ») remplace celle du jour.
- **Rétention** : on garde les **10** dernières sauvegardes automatiques du dossier ; les plus anciennes `budget-auto-*.json` sont supprimées. Aucun autre fichier du dossier n'est touché (ni les exports manuels `budget-AAAA-MM-JJ.json`).

### Destinations

- **Dossier sur le téléphone** (V01) : choisi une fois par le sélecteur de dossier du système (Storage Access Framework, `ACTION_OPEN_DOCUMENT_TREE`), avec une permission persistante (`takePersistableUriPermission`). Les fichiers y sont écrits ensuite sans rien demander. Si la permission est perdue (dossier supprimé, app réinstallée), échec signalé « Dossier introuvable : choisissez-le de nouveau ».
- **Google Drive** (V02) : le sélecteur de dossier du système ne permet pas de choisir un dossier Drive (le fournisseur Drive n'accepte pas l'accès à un dossier entier). Il faut donc l'API Drive :
  - connexion Google (`google_sign_in`), portée minimale **`drive.file`** (l'app ne voit que les fichiers qu'elle crée) ;
  - l'app crée un dossier « Budget » (nom modifiable) à la racine du Drive, et y écrit les sauvegardes ;
  - le jeton est géré par le SDK Google ; rien n'est stocké en clair ; « Se déconnecter » révoque l'accès.
  - Prérequis humain : un projet Google Cloud avec l'API Drive activée et un client OAuth Android (nom de paquet + empreinte SHA-1 de la clé de signature). Le ticket V02 est `ready-for-human` pour cette partie.
  - Nouvel hôte réseau (`www.googleapis.com`), à inscrire dans la politique de confidentialité (`docs/privacy/`).
- **Proton Drive** : pas d'API publique pour les apps tierces à ce jour, et l'app Proton Drive Android n'expose pas de dossier au sélecteur de dossiers du système. **Hors périmètre** tant que l'un des deux n'existe pas. Contournement documenté dans l'app : choisir un dossier local, puis le téléverser depuis l'app Proton Drive. À revérifier au moment de développer V01 : si le sélecteur de dossiers propose Proton Drive (ou Google Drive) sur le téléphone, la destination « Dossier » marche telle quelle, sans code en plus.

### Réglages

Section **Données**, au-dessus de « Exporter une sauvegarde » :

- Ligne « Sauvegarde automatique » (`Key('settings.autoBackup')`) : sous-titre « Chaque jour · Dossier Documents/Budget · dernière aujourd'hui 08:12 », ou « Désactivée ». Ouvre une feuille :
  - Fréquence : Désactivée / Chaque jour / Chaque semaine (sélecteur segmenté) ;
  - Destination : « Dossier sur le téléphone » (affiche le nom du dossier, « Choisir un dossier ») ou « Google Drive » (affiche le compte et le dossier, « Se connecter » / « Se déconnecter ») ;
  - Dernière sauvegarde : date, heure, destination, ou dernier échec et sa raison ;
  - Bouton « Sauvegarder maintenant » (même chemin que l'automatique, toast de succès) ;
  - Mention : « Contient vos opérations, sans les secrets bancaires. Les 10 dernières sont gardées. »
- Choisir une fréquence sans destination ouvre directement le choix de la destination ; sans destination, la sauvegarde reste désactivée.
- Les réglages (fréquence, destination, date de la dernière réussite) sont inclus dans la sauvegarde JSON et restaurés, sauf l'URI de dossier et le compte Google (propres à l'appareil) : après restauration sur un autre téléphone, la destination est à rechoisir.

### Frontières

- Nouvelle frontière `BackupDestination` (écrire un fichier, lister / supprimer les `budget-auto-*.json`, décrire la destination), avec deux implémentations Android (dossier SAF, Google Drive) et un `FakeBackupDestination` en mémoire pour les tests. À ajouter à la liste « Frontières mockées » de `docs/dev/rules.md`.

### Hors périmètre

- Proton Drive (voir plus haut), restauration automatique, chiffrement du fichier par mot de passe (à envisager : la sauvegarde contient tout l'historique), sauvegarde en arrière-plan.
