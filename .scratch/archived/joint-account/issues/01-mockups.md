# Maquettes : qui fait l'opération, compte joint sur deux téléphones

Status: resolved
Type: task
Blocked by: aucun
UI: non

Spec: `.scratch/joint-account/spec.md` (toutes les sections)

## À faire

Dans `docs/product/maquette/index.html`, avec le style existant :

- **Qui fait l'opération** : interrupteur « Compte joint » et prénoms dans « Modifier le compte », « Fait par » dans la saisie, pastille dans les listes, étiquette « Joint » sur la carte du compte.
- **Partage** : écran `?screen=joint` (pas encore partagé, partagé, autre téléphone introuvable), feuilles d'association (QR code, scan, code à comparer, où mettre le compte), choix entre deux versions, arrêt du partage. Entrées depuis Comptes et Synchro.

## Critères d'acceptation

- [x] Chaque état de la spec se voit dans la maquette, par un geste ou une URL.
- [x] Aucune erreur dans la console pendant les deux parcours.
- [x] L'utilisateur a validé la maquette « qui fait l'opération ».
- [x] L'utilisateur a validé la maquette du partage.
- [x] Après validation : `Status: ready-for-agent` dans la spec, Y02 et Y03, et date de validation dans la spec.

## Answer

- **Construit** : les deux maquettes et leurs états, la spec, les tickets Y02 et Y03, la phase 15 de la roadmap.
- **Décisions** : « Fait par » est sous le montant, visible sans défiler. Une opération sans personne n'a pas de pastille.
- **Corrigé en passant** : dans la maquette, enregistrer une opération modifiée levait une erreur et n'affichait pas « Opération modifiée ».
- **Vérifié** : les deux parcours dans le navigateur, sans erreur de console après cette correction.
- **Validé** par l'utilisateur le 2026-12-26 (les deux maquettes).
