# Supprimer une habitude annuelle

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Supprimer une habitude annuelle)

## À faire

- `AnnualHabitRepository` : état par clé `enabled | disabled | deleted` (absent : `enabled`). `watchDeleted()` / `deleted()` à côté de `watchDisabled()` ; `setEnabled` garde son sens, `delete(key)` et `restore(key)` (restaure activée).
- Drift : la table `AnnualHabits` passe de `enabled` à `state` (texte), migration du schéma (`enabled = false` → `disabled`, `true` → `enabled`). À enchaîner proprement avec la migration de G03 si elle passe avant. Sauvegarde JSON : l'état ; un fichier ancien (`enabled` booléen) se lit toujours.
- `lib/application/forecast.dart` (et `stats.dart`) : une habitude supprimée est exclue de la liste et traitée comme désactivée pour la classification (ADR 0006, H01) : ses dépenses redeviennent `variable`.
- Saison : chaque ligne d'habitude (visible ou repliée) a un bouton corbeille `Key('habit.<key>.delete')` (48 dp, tooltip « Supprimer l'habitude ») et est un `Dismissible` (balayage vers la gauche) ; confirmation « Supprimer cette habitude ? » ; puis `SnackBar` « Habitude supprimée » avec « Annuler ». En bas de la liste, ligne `Key('stats.season.deletedHabits')` « N habitudes supprimées » qui ouvre une feuille ; chaque habitude y a un bouton « Restaurer » (`Key('habit.<key>.restore')`).
- Section Programmés de Comptes : même balayage sur `Key('habit.<key>')`.
- Libellés fr / en.

## Critères d'acceptation

- [ ] Supprimer une habitude de la démo depuis Saison : elle disparaît de Saison et de Comptes, et la prévision du mois et le solde prévu ne la comptent plus.
- [ ] Ses dépenses passées comptent alors dans la moyenne journalière et les coefficients saisonniers, comme une habitude désactivée (test domaine ou application chiffré).
- [ ] Recalculer (nouveau lancement, même historique) ne la fait pas revenir.
- [ ] « Annuler » dans le message la remet dans l'état précédent (activée ou désactivée).
- [ ] La feuille des habitudes supprimées la restaure, activée.
- [ ] Une base avec une habitude désactivée (`enabled = false`) migre en `disabled`.
- [ ] Export / restauration de sauvegarde : l'habitude supprimée le reste ; une ancienne sauvegarde (`enabled` booléen) se restaure.
- [ ] E2E : supprimer une habitude dans Saison, puis la restaurer.
