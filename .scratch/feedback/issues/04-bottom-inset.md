# Marge de fin de page sous la barre de navigation

Status: ready-for-agent
Type: bug
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Fin de page)

## À faire

- Une seule source pour la marge basse des écrans à onglets (par ex. `navBarClearance(context)` dans `lib/ui/shell.dart` ou `lib/ui/widgets/`) : hauteur de la barre (68) + marge (16) + `MediaQuery.viewPadding.bottom` + 24.
- L'utiliser dans Accueil, Statistiques, Comptes, Régularisation (aujourd'hui `112` / `110` en dur, qui ignorent l'encart système Android).
- Vérifier Réglages et les feuilles du bas (`bottom_sheet_scaffold.dart`) avec un encart système : rien de masqué derrière la barre système.

## Critères d'acceptation

- [ ] Test widget avec `viewPadding.bottom = 48` : après défilement jusqu'en bas, le dernier élément de chaque écran à onglet est entièrement au-dessus de la barre de navigation.
- [ ] Sans encart (0), le rendu actuel est conservé à quelques pixels près.
- [ ] E2E : suite inchangée ; capture de Comptes défilé en bas.
