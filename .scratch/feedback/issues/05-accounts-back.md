# Retour depuis l'onglet Comptes

Status: ready-for-agent
Type: bug
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Retour de Comptes)

## À faire

- Le bouton retour de Comptes sélectionne l'onglet Accueil (`mainTabProvider`) au lieu de `Navigator.pop`, qui ne fait rien sur un onglet.
- Retour système Android (`PopScope` dans `Shell`) : depuis un onglet autre qu'Accueil, revient à l'Accueil ; depuis l'Accueil, comportement par défaut (quitter).
- Bouton retour : `Semantics` bouton, cible 48 dp.

## Critères d'acceptation

- [ ] Comptes → toucher Retour → l'accueil s'affiche.
- [ ] Statistiques → retour système → l'accueil s'affiche.
- [ ] E2E : aller dans Comptes, revenir à l'accueil par le bouton.
