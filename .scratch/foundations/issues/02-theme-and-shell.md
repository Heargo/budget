# Thème, palettes et navigation principale

Status: ready-for-agent
Type: task
Blocked by: F01, M01
UI: oui

Spec: `../spec.md` (palettes)

## À faire

- `lib/ui/theme/palettes.dart` : `Palette` (bg, a1, a2, a3, accent, soft, `categoryColors` ×8, + communs) et les 4 palettes du spec, `PaletteId` (`pastel`, `ocean`, `sunset`, `sage`).
- `BudgetTheme` : `ThemeData` Material 3 (Poppins, fond `bg`, boutons pilule noirs) + `ThemeExtension<Palette>` ; accès `context.palette`.
- `paletteProvider` : palette courante, persistée dans la table `settings` (M01), Pastel par défaut.
- Composants partagés (`lib/ui/widgets/`) : `DarkCard`, `PastelCard`, `PillChip` (sélectionné = noir), `IconCircle`, `SectionHeader` (titre + action), `BottomSheetScaffold` (poignée, titre, fond).
- Shell : barre de navigation flottante noire (Accueil, Statistiques, « + » central en couleur a2, Comptes, Synchro avec pastille de compteur), écrans vides pour chacun ; « + » ouvre l'écran Ajout (vide pour l'instant).

## Critères d'acceptation

- [ ] Test widget : changer `paletteProvider` vers Océan change la couleur de fond de l'écran (`#F0F3F7`).
- [ ] Test : la palette choisie est relue depuis la base au redémarrage du conteneur.
- [ ] Test widget : chaque entrée de la barre mène à son écran (titre visible) ; « + » ouvre « Nouvelle opération ».
- [ ] E2E : naviguer Accueil → Statistiques → Comptes → Synchro → Accueil.
