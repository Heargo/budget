# Palettes plus vives et 16 couleurs de catégorie et de compte

Status: claimed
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
- `categoryColors` (16) : `#CDDEF3`, `#CDF3F0`, `#D1CDF3`, `#CDEAF3`, `#CDF3DA`, `#DAE0E7`, `#D4F3CD`, `#F3CDE0`, `#F3E8CD`, `#E7CDF3`, `#CDF3E7`, `#F3D7CD`, `#CDD2F3`, `#F3F2CD`, `#F3CDF3`, `#DBE4E6`

### Sunset

- `bg` `#F7F4F3`, `a1` `#F3D5CD`, `a2` `#F3E7CD`, `a3` `#E3CDF3`, `accent` `#DA572F`, `soft` `#FAEEEB`
- `categoryColors` (16) : `#F3D5CD`, `#F3E7CD`, `#E3CDF3`, `#F3CDDA`, `#F3DFCD`, `#E4F3CD`, `#E7DEDA`, `#CDE4F3`, `#F3CDF3`, `#F3F0CD`, `#CDF3F3`, `#F3CDCD`, `#D4CDF3`, `#CDF3CD`, `#F3CDE7`, `#E6E2DB`

### Sauge

- `bg` `#F4F7F3`, `a1` `#DDF3CD`, `a2` `#F3E8CD`, `a3` `#CDEBF3`, `accent` `#519438`, `soft` `#EFFAEB`
- `categoryColors` (16) : `#DDF3CD`, `#F3E8CD`, `#CDEBF3`, `#F3E0CD`, `#CDD7F3`, `#E7E3DA`, `#CDF3E0`, `#F3D2CD`, `#EDF3CD`, `#E0CDF3`, `#CDF3F3`, `#F3CDDA`, `#CDF3CD`, `#CDE0F3`, `#F3F0CD`, `#E0E6DB`

## Critères d'acceptation

- [ ] Les quatre palettes ont exactement les valeurs ci-dessus ; `categoryColors.length == 16` pour chacune.
- [ ] Une catégorie en `ColorRef.palette(3)` garde la teinte rose après la mise à jour.
- [ ] Nouvelle catégorie : 16 couleurs + personnalisée visibles à 390 dp sans défilement ; choisir la 12e l'enregistre en `ColorRef.palette(11)`.
- [ ] Feuille de compte : mêmes 16 couleurs.
- [ ] Contraste : `ink` sur chacune des 16 couleurs ≥ 7:1 (texte des tuiles).
- [ ] Les tests de palettes (F02, G10) passent, adaptés aux nouvelles valeurs ; E2E : la suite passe.

## Baseline

`flutter test` : ~1240 tests verts (après C06), plus les instables connus.

## Seams

- **`Palettes` (`lib/ui/theme/palettes.dart`)** testées directement : valeurs exactes des quatre palettes, 16 `categoryColors`, teinte des 8 premières conservée, contraste `ink` ≥ 7:1 sur chaque couleur ; rate l'UI.
- **Sélecteur de couleur en test widget** (`pumpApp`, `DemoData`, vue 390 dp) : feuille Nouvelle catégorie et feuille de compte, 16 pastilles + personnalisée visibles sans défilement horizontal, choisir la 12e enregistre `ColorRef.palette(11)` (lecture du dépôt) ; restauration d'une sauvegarde avec un index jusqu'à 15 ; rate le rendu exact.
- **E2E `integration_test/new_category_test.dart`** (existant, complété) : créer une catégorie avec la 12e couleur.

## Red

## Green

## Review

## Answer
