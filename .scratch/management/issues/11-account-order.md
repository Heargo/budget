# Ordre d'affichage des comptes et des catégories

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: aucune (retour d'usage, 2026-11-29)

## À faire

- Comptes et catégories ont un ordre d'affichage choisi par l'utilisateur : colonne `sortOrder` sur `Accounts` et sur `Categories` (une seule migration Drift, `schemaVersion` + 1, `just schema-dump`) ; l'existant garde son ordre actuel ; un nouveau compte ou une nouvelle catégorie se place en dernier.
- `AccountRepository` et `CategoryRepository` : les lectures rendent les éléments triés par `sortOrder` ; `reorder(List<String> ids)` écrit le nouvel ordre en une transaction. Les catégories sont ordonnées par type (dépenses et revenus séparément).
- Écran Comptes : « Réorganiser » ouvre une liste réordonnable (`ReorderableListView`, poignée de glisser), « Terminé » enregistre.
- Réglages › Catégories : même « Réorganiser », par type.
- L'ordre est le même partout :
  - comptes : cartes de l'écran Comptes, sélecteur de compte de l'Ajout, pastilles de filtre de l'accueil et des Statistiques, Réglages (compte par défaut), feuilles de choix de compte ;
  - catégories : grille de l'Ajout, Réglages, filtres de la liste des opérations, budget par catégorie. Les listes triées par montant (Statistiques, accueil) gardent leur tri par montant.
- Les éléments archivés restent après les actifs.
- Sauvegarde JSON (ADR 0007) : l'ordre est exporté et restauré ; absent dans une ancienne sauvegarde → ordre actuel.
- Libellés fr / en.

## Critères d'acceptation

- [ ] Déplacer Livret A en premier : l'écran Comptes, l'Ajout et les pastilles de l'accueil le montrent en premier.
- [ ] Déplacer une catégorie de dépense en premier : la grille de l'Ajout et les Réglages la montrent en premier ; l'ordre des revenus ne change pas.
- [ ] L'ordre survit au redémarrage et à une sauvegarde restaurée ; une ancienne sauvegarde sans ordre se restaure sans erreur.
- [ ] Migration : une base v8 garde ses comptes et ses catégories dans l'ordre d'avant.
- [ ] Un compte ou une catégorie ajoutés apparaissent en dernier.
- [ ] E2E : réorganiser les comptes puis retrouver l'ordre sur l'accueil ; réorganiser les catégories puis retrouver l'ordre dans l'Ajout.
