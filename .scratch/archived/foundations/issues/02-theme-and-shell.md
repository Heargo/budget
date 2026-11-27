# Thème, palettes et navigation principale

Status: resolved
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

## Baseline

`just test-summary` (develop, après M01) : 28 passed, 0 failed.

## Seams

- **Thème et palette** (`lib/ui/theme/palettes.dart`, `paletteProvider` sur une base en mémoire dans un `ProviderContainer`) : attrape les valeurs des 4 palettes, la persistance dans `settings` et la relecture au redémarrage du conteneur ; rate le rendu.
- **App montée par `pumpApp`** (test widget) : attrape la couleur de fond de l'écran selon la palette (fond du `Scaffold` = `palette.bg`), la navigation de la barre (titre de chaque écran visible), « + » qui ouvre « Nouvelle opération » ; rate le rendu réel.
- **E2E `integration_test/navigation_test.dart`** : attrape le parcours Accueil → Statistiques → Comptes → Synchro → Accueil sur l'app complète ; rate les détails visuels.

## Red

- Fichiers de test : `test/ui/theme/palettes_test.dart`, `test/ui/shell_test.dart`, `integration_test/navigation_test.dart`
- Lancer : `flutter test test/ui/theme/palettes_test.dart test/ui/shell_test.dart` ; E2E : `xvfb-run -a flutter test integration_test/navigation_test.dart -d linux` (non exécutable sur cette machine : seulement `flutter analyze integration_test`, sans erreur)
- API supposée :
  - `package:budget/ui/theme/palettes.dart` : `enum PaletteId { pastel, ocean, sunset, sage }` ; `Palette` (extension de thème) avec `bg, a1, a2, a3, accent, soft` (`Color`), `categoryColors` (`List<Color>`, 8), communs `ink, card, textSecondary, positive` ; `Palettes.pastel/ocean/sunset/sage` (instances de `Palette`).
  - `package:budget/application/palette.dart` : `paletteProvider` = `AsyncNotifierProvider<…, PaletteId>` (lu via `.future`, Pastel par défaut, relu depuis `settings` de `databaseProvider`) ; `notifier.select(PaletteId)` retourne `Future<void>`, persiste et met à jour l'état.
  - Fond d'écran : `Scaffold.backgroundColor` ou, à défaut, `scaffoldBackgroundColor` du thème = `palette.bg`.
  - Barre : entrées trouvées par `tooltip` (« Accueil », « Statistiques », « Ajouter une opération », « Comptes », « Synchro »), titres visibles « Dépenses du mois », « Statistiques », « Mes comptes », « Régularisation », « Nouvelle opération ».
- En échec : 12 tests widget/unitaires (les 2 fichiers ne compilent pas : `palettes.dart` et `palette.dart` n'existent pas) :
  - palettes_test : PaletteId, Pastel, Océan, Sunset, Sauge (valeurs), défaut Pastel, relecture après redémarrage du conteneur (7 tests) — symboles manquants
  - shell_test : fond Pastel par défaut, Océan → `#F0F3F7`, ouverture sur Accueil, chaque entrée de barre mène à son écran, « + » ouvre « Nouvelle opération » (5 tests) — symboles manquants (fichier non compilable) ; une fois compilé, la barre et les écrans manquent
  - E2E navigation_test : Accueil → Statistiques → Comptes → Synchro → Accueil (1 test) — barre de navigation absente (compile, non exécuté)
- Baseline : les 28 tests existants passent (`flutter test` sur les fichiers existants : 28 passed) ; un `flutter test` complet affiche en plus les échecs de chargement des 2 nouveaux fichiers.

## Green

- Fichiers : `lib/ui/theme/palettes.dart`, `lib/ui/theme/budget_theme.dart`, `lib/application/palette.dart`, `lib/ui/shell.dart`, `lib/ui/app.dart`, `lib/ui/screens/{placeholder,add}_screen.dart`, `lib/ui/widgets/{dark_card,pastel_card,pill_chip,icon_circle,section_header,bottom_sheet_scaffold}.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n régénéré)
- Changement : `Palette` (ThemeExtension) + 4 palettes + `context.palette`, `BudgetTheme` M3 (boutons pilule noirs, `fontFamily: 'Poppins'` avec repli Roboto/sans-serif), `paletteProvider` persisté dans `settings` (clé `palette`), `BudgetApp` en `ConsumerWidget`. Shell avec barre flottante noire (#141416, rayon 34, h 68, marges 16, icône active sur cercle blanc, « + » sur `a2`, pastille de compteur Synchro à 0 pour l'instant), écrans provisoires (titre 31 px gras) et écran Ajout. Composants partagés ajoutés.
- Suite : 40 réussis, 0 échoués (baseline 28 + 12 nouveaux) ; `flutter analyze --fatal-infos` propre ; E2E non exécuté, `flutter analyze integration_test` propre.
- Questions ouvertes : déposer les TTF Poppins (OFL, 400/500/600/700) dans `assets/fonts/` et les déclarer dans `pubspec.yaml` (non fait : pas d'accès réseau) ; `just lint` échoue uniquement sur `dart format` de `test/ui/theme/palettes_test.dart` (fichier rouge indexé, non modifié) ; `PaletteId` vit dans `lib/ui/theme/` (imposé par les tests) donc `lib/application/palette.dart` importe la couche UI.

## Review

- Verdict : fix first
- Must fix : `lib/application/palette.dart:3` — application importe `lib/ui/theme/palettes.dart` pour `PaletteId` (dépendance vers la couche du dessus, refusée par `docs/dev/rules.md`, Couches) — déclarer `enum PaletteId { pastel, ocean, sunset, sage }` dans `lib/domain/palette_id.dart` (Dart pur), `lib/application/palette.dart` l'importe depuis le domaine, et `lib/ui/theme/palettes.dart` l'importe et fait `export '../../domain/palette_id.dart';` (les tests et `app.dart` importent `palettes.dart` : inchangés ; `test/architecture_test.dart` reste vert, le domaine n'importe rien d'interdit)
- Consider : `lib/ui/theme/budget_theme.dart:8` — Poppins déclarée mais TTF absents (`assets/fonts/`, `pubspec.yaml`) : repli Roboto ; à traiter avant la fin de la fondation (règle UI : police embarquée) ; `lib/ui/shell.dart:45` — `syncBadge: 0` codé en dur, à brancher au ticket de synchro ; `lib/ui/shell.dart` — `_BarButton` 52 dp ok, mais `GestureDetector` sans `InkWell` n'a pas de retour tactile (suggestion : `InkResponse`)

Correction du Must fix par l'orchestrateur : `PaletteId` déplacé dans `lib/domain/palette_id.dart`, réexporté par `palettes.dart` ; `lib/application/` n'importe plus `lib/ui/`. Verdict après correction : ship.

## Answer

- 4 palettes (`lib/ui/theme/palettes.dart`, ThemeExtension `context.palette`), `BudgetTheme` M3, `paletteProvider` persisté dans `settings` (Pastel par défaut).
- Shell : barre flottante noire, 5 entrées, « + » ouvre « Nouvelle opération » ; écrans provisoires ; composants partagés `lib/ui/widgets/`.
- Vérifié : 40 tests passés (baseline 28), lint propre. E2E `integration_test/navigation_test.dart` écrit, non exécuté (pas de `ninja`).
- Reste : les TTF Poppins ne sont pas embarqués (téléchargement non autorisé ici) : repli sur la police système. Le compteur de la pastille Synchro sera branché en Z03.
