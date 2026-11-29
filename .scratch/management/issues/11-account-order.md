# Ordre d'affichage des comptes

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: aucune (retour d'usage, 2026-11-29)

## À faire

- Les comptes ont un ordre d'affichage choisi par l'utilisateur : colonne `sortOrder` sur `Accounts` (migration Drift, `schemaVersion` + 1, `just schema-dump`) ; les comptes existants gardent leur ordre actuel ; un nouveau compte se place en dernier.
- `AccountRepository` : `watchAll` et les lectures rendent les comptes triés par `sortOrder` ; `reorder(List<String> ids)` écrit le nouvel ordre en une transaction.
- Écran Comptes : « Réorganiser » (ou appui long + glisser) ouvre une liste réordonnable (`ReorderableListView`, poignée de glisser), « Terminé » enregistre.
- L'ordre est le même partout : cartes de l'écran Comptes, sélecteur de compte de l'Ajout, pastilles de filtre de l'accueil et des Statistiques, Réglages (compte par défaut), feuilles de choix de compte.
- Les comptes archivés restent après les actifs.
- Sauvegarde JSON (ADR 0007) : l'ordre est exporté et restauré ; absent dans une ancienne sauvegarde → ordre actuel.
- Libellés fr / en.

## Critères d'acceptation

- [ ] Déplacer Livret A en premier : l'écran Comptes, l'Ajout et les pastilles de l'accueil le montrent en premier.
- [ ] L'ordre survit au redémarrage et à une sauvegarde restaurée ; une ancienne sauvegarde sans ordre se restaure sans erreur.
- [ ] Migration : une base v8 garde ses comptes dans l'ordre d'avant.
- [ ] Un compte ajouté apparaît en dernier.
- [ ] E2E : réorganiser les comptes puis retrouver l'ordre sur l'accueil.
