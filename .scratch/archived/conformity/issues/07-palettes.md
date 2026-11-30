# Palettes plus vives et 16 couleurs de catégorie et de compte

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md` (Palettes, option A). Maquette : `docs/product/maquette/index.html`, `var PAL` (toutes les vues ; essai : Ajout › + Nouvelle › Couleur). Code : `lib/ui/theme/palettes.dart`, `lib/ui/widgets/color_row.dart`.

## À faire

- Remplacer les valeurs des quatre palettes par celles ci-dessous (option A « douce + » : même teinte qu'avant, un peu plus saturée ; accent plus franc).
- `categoryColors` passe de 8 à **16** couleurs par palette. Les 8 premières gardent l'ordre et la teinte des anciennes : un `ColorRef.palette(i)` déjà enregistré (catégorie, compte) garde la même couleur, en plus vive.
- Sélecteur de couleur (`ColorRow` : nouvelle catégorie, modification de catégorie, feuille de compte) : les 16 pastilles + la couleur personnalisée, sur deux lignes qui passent à la ligne (pas de défilement horizontal), pastilles 34, cible ≥ 44 dp.
- `chartSeriesColors` et tout ce qui lit `a1`–`a3` / `accent` suit sans autre changement.
- Sauvegarde JSON : `ColorRef.palette(i)` jusqu'à 15 accepté à la restauration ; un index hors bornes retombe sur 0 (comme aujourd'hui).

### Pastel

- `bg` `#F4F3F7`, `a1` `#DBCDF3`, `a2` `#CDF3E5`, `a3` `#F3E0CD`, `accent` `#8251D6`, `soft` `#F0EBFA`
- `categoryColors` (16) : `#DBCDF3`, `#CDF3E5`, `#F3E0CD`, `#F3CDD7`, `#CDE0F3`, `#F3EECD`, `#DAF3CD`, `#E7E0DA`, `#CDEDF3`, `#F3CDF3`, `#F3D4CD`, `#CDF3D4`, `#CDD2F3`, `#ECF3CD`, `#F3CDE5`, `#DDDBE6`

### Océan

- `bg` `#F3F5F7`, `a1` `#CDDEF3`, `a2` `#CDF3F0`, `a3` `#D1CDF3`, `accent` `#2F68DA`, `soft` `#EBF0FA`
- `categoryColors` (16) : `#CDDEF3`, `#CDF3F0`, `#D1CDF3`, `#CDEAF3`, `#DAE0E7`, `#D4F3CD`, `#F3CDE0`, `#F3E8CD`, `#CDF3DA`, `#E7CDF3`, `#CDF3E7`, `#F3D7CD`, `#CDD2F3`, `#F3F2CD`, `#F3CDF3`, `#DBE4E6`

### Sunset

- `bg` `#F7F4F3`, `a1` `#F3D5CD`, `a2` `#F3E7CD`, `a3` `#E3CDF3`, `accent` `#DA572F`, `soft` `#FAEEEB`
- `categoryColors` (16) : `#F3D5CD`, `#F3E7CD`, `#E3CDF3`, `#F3CDDA`, `#F3DFCD`, `#EEF3CD`, `#CDE4F3`, `#E7DEDA`, `#F3CDCD`, `#F3CDF3`, `#F3F0CD`, `#CDF3F3`, `#D4CDF3`, `#CDF3CD`, `#F3CDE7`, `#E6E2DB`

### Sauge

- `bg` `#F4F7F3`, `a1` `#DDF3CD`, `a2` `#F3E8CD`, `a3` `#CDEBF3`, `accent` `#519438`, `soft` `#EFFAEB`
- `categoryColors` (16) : `#DDF3CD`, `#F3E8CD`, `#CDEBF3`, `#F3E0CD`, `#CDD7F3`, `#E7E3DA`, `#CDF3E0`, `#F3D2CD`, `#EDF3CD`, `#E0CDF3`, `#CDF3F3`, `#F3CDDA`, `#CDF3CD`, `#CDE0F3`, `#F3F0CD`, `#E0E6DB`

## Critères d'acceptation

- [x] Les quatre palettes ont exactement les valeurs ci-dessus ; `categoryColors.length == 16` pour chacune.
- [x] Une catégorie en `ColorRef.palette(3)` garde la teinte rose après la mise à jour.
- [x] Nouvelle catégorie : 16 couleurs + personnalisée visibles à 390 dp sans défilement ; choisir la 12e l'enregistre en `ColorRef.palette(11)`.
- [x] Feuille de compte : mêmes 16 couleurs.
- [x] Contraste : `ink` sur chacune des 16 couleurs ≥ 7:1 (texte des tuiles).
- [x] Les tests de palettes (F02, G10) passent, adaptés aux nouvelles valeurs ; E2E : la suite passe.

## Baseline

`flutter test` : ~1240 tests verts (après C06), plus les instables connus.

## Seams

- **`Palettes` (`lib/ui/theme/palettes.dart`)** testées directement : valeurs exactes des quatre palettes, 16 `categoryColors`, teinte des 8 premières conservée, contraste `ink` ≥ 7:1 sur chaque couleur ; rate l'UI.
- **Sélecteur de couleur en test widget** (`pumpApp`, `DemoData`, vue 390 dp) : feuille Nouvelle catégorie et feuille de compte, 16 pastilles + personnalisée visibles sans défilement horizontal, choisir la 12e enregistre `ColorRef.palette(11)` (lecture du dépôt) ; restauration d'une sauvegarde avec un index jusqu'à 15 ; rate le rendu exact.
- **E2E `integration_test/new_category_test.dart`** (existant, complété) : créer une catégorie avec la 12e couleur.

## Red

- Fichiers de test : `test/ui/theme/palette_values_test.dart`, `test/ui/widgets/color_row_sixteen_test.dart`, `integration_test/new_category_test.dart` (1er test complété : 12e couleur)
- Lancer : `timeout 120 flutter test test/ui/theme/palette_values_test.dart test/ui/widgets/color_row_sixteen_test.dart` ; `just e2e-file new_category`
- En échec : 11 tests
  - Pastel / Ocean / Sunset / Sage values — anciennes valeurs, 8 couleurs au lieu de 16
  - teinte des 8 premières — la palette n'a que 8 couleurs (hasLength 16)
  - contraste ink >= 7:1 — idem (16 requis)
  - ColorRef.palette(15) — résout via modulo 8 (aujourd'hui ancienne couleur)
  - sheet Nouvelle catégorie 16 + perso, 2 lignes, cible >= 44 — pastille 36 de haut, 9 pastilles seulement
  - 12e couleur -> palette(11) — « Couleur 12 » n'existe pas
  - feuille de compte 16 + perso — idem que Nouvelle catégorie
  - restauration palette 15 — résolution en pastel 16e couleur (DDDBE6) fausse
  - E2E new_category (Vacances, 12e couleur, colorIndex 11) — « Couleur 12 » absente
- À adapter (valeurs figées) : `test/ui/theme/palettes_test.dart` (l.12-109, 8 couleurs + anciennes valeurs), `test/ui/screens/settings/settings_screen_test.dart:26`, `test/ui/shell_test.dart:23`, `integration_test/settings_test.dart:34` (bg Pastel `F2F2F4` -> `F4F3F7`).

## Green

- Fichiers : `lib/ui/theme/palettes.dart`, `lib/ui/widgets/color_row.dart`, `docs/dev/rules.md` (8 -> 16 couleurs)
- Changement : valeurs des 4 palettes et 16 `categoryColors` du ticket ; `ColorRow` : pastilles 34 dans une cible 36x44, `Wrap` sans espacement (9 + 8 sur 2 lignes à 390 dp).
- Suite : 1237 réussis / 5 échoués ; échecs et tests à corriger : voir le rapport du subagent (palette_values hue Ocean #4, color_row_sixteen compte, settings_screen, shell, edit_account_button).
- Questions ouvertes : test teinte vs valeurs du ticket (Ocean #4) ; test feuille de compte sans ensureVisible.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - `test/ui/shell_test.dart:26`, `test/ui/screens/settings/settings_screen_test.dart:22` : les titres de test citent encore les anciens fonds (#F0F3F7, #F6F2F0) alors que les assertions attendent #F3F5F7 et #F7F4F3. Mettre les titres à jour.
  - `.scratch/conformity/issues/07-palettes.md` (## Green) : mentionne encore les 5 échecs et les « questions ouvertes » (Ocean #4, ensureVisible), maintenant résolus. À nettoyer avant l'archivage.

## Answer

- Quatre palettes à l'option A « douce + » (valeurs ci-dessus) et 16 `categoryColors` chacune ; `ColorRef.palette(i)` résout jusqu'à 15.
- `ColorRow` (nouvelle catégorie, modification de catégorie, feuille de compte) : 16 pastilles + personnalisée sur deux lignes à 390 dp, cible 36x44, tooltips « Couleur N ».
- Correction de la proposition : l'ordre des couleurs 5 à 8 d'Océan et de Sunset ne gardait pas les anciennes teintes ; remis dans l'ordre (ticket, code, maquette, tests) et Sunset n°6 devient `#EEF3CD`. Les 8 premières de chaque palette gardent leur teinte à ±12° (testé). Les questions ouvertes de la section Green sont résolues par cette correction et par les tests adaptés ci-dessous.
- Tests existants adaptés : fonds attendus des palettes (settings_screen_test, shell_test, integration_test/settings_test, mockup_conformity_test) ; `ensureVisible` / `scrollUntilVisible` avant des taps repoussés hors vue (edit_account_button_test, color_row_sixteen_test) ; `palettes_test` aux nouvelles valeurs. `docs/dev/rules.md` : 16 couleurs.
- Vérifié : `flutter test` 1242 verts ; `just lint` propre ; E2E `new_category`, `settings`, `mockup_conformity` verts.
