# Écran Réglages : palette et catégories

Status: ready-for-agent
Type: task
Blocked by: F02, S03
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [ ] Choisir Sunset change le fond de l'app (`#F6F2F0`) et survit à un redémarrage (conteneur recréé sur la même base).
- [ ] Les groupes affichent « Dépenses · 8 » et « Revenus · 3 » avec `DemoData`.
- [ ] « + Ajouter » du groupe Revenus ouvre la feuille avec le type Revenu.
- [ ] Les interrupteurs de synchro et de biométrie sont persistés.
- [ ] E2E : Réglages → Océan → retour accueil, le fond a changé (vérifié par la couleur exposée en `Semantics` de l'écran ou par une `Key`).
