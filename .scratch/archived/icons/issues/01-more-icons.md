# Plus d'icônes de catégorie, en groupes

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md`

## À faire

- `lib/ui/widgets/category_icons.dart` : la liste groupée des icônes du spec (ids, `IconData`, groupe) ; `categoryIcon(id)` connaît tous les nouveaux ids et garde les anciens.
- Sélecteur d'icône (`new_category_sheet.dart`, utilisé par S03 et R02) : un titre par groupe, une zone qui défile, des cibles de 48 dp avec un tooltip et `Semantics`, une `Key('category.icon.<id>')` par icône.
- Libellés des icônes et des groupes dans `app_fr.arb` et `app_en.arb`.
- `_legacyIcon` (`lib/application/import.dart`) : la correspondance de toutes les icônes de l'ancienne app listées dans le spec.

## Critères d'acceptation

- [ ] Le sélecteur propose au moins 50 icônes, sous 8 titres de groupe.
- [ ] Chaque icône a un tooltip localisé (fr et en) et une cible d'au moins 48 dp.
- [ ] Créer une catégorie avec l'icône « animaux » l'enregistre et l'affiche dans Réglages, l'écran Ajout et l'accueil.
- [ ] Une catégorie de démo à icône ancienne (`cart`, `fork`…) s'affiche toujours avec la même icône.
- [ ] Importer une sauvegarde dont une catégorie a l'icône `sport`, `heart` ou `bank` donne l'icône correspondante, et non l'icône par défaut.
- [ ] Modifier une catégorie (R02) rouvre le sélecteur sur son icône.
- [ ] E2E : créer une catégorie en choisissant une icône d'un groupe du bas du sélecteur.

## Baseline

`just test-summary` : All tests passed (574).

## Seams

- **API publique de `lib/ui/widgets/category_icons.dart`** testée directement : la liste groupée (≥ 50 ids, 8 groupes, ids uniques), `categoryIcon(id)` connaît chaque nouvel id et garde les anciens (`cart`, `home`, `car`, `fork`…) sur la même icône. Attrape un id oublié ; rate le rendu.
- **Feuilles Nouvelle catégorie / Modifier la catégorie en test widget** (`pumpApp`, `DemoData`) : 8 titres de groupe, `Key('category.icon.<id>')` par icône avec tooltip fr / en et cible ≥ 48 dp, choisir « animaux » (en bas, après défilement) enregistre la catégorie avec cet icône, la modification rouvre sur l'icône. Attrape le câblage ; rate l'appareil.
- **Cas d'usage `applyLegacyImport`** dans un `ProviderContainer` sur une sauvegarde construite dans le test (ou `sample.mmbackup`) : catégories à icône `sport`, `heart`, `bank` → icônes correspondantes, pas l'icône par défaut. + **E2E** `integration_test/new_category_test.dart` : créer une catégorie avec une icône d'un groupe du bas.

## Red

- Fichiers de test : `test/ui/widgets/category_icons_test.dart`, `test/ui/screens/add/new_category_sheet_test.dart` (adapté : plus de liste de 12 icônes, choix d'icône par clé avec défilement), `test/application/import_legacy_backup_test.dart` (nouveau test), `integration_test/new_category_test.dart` (nouvel E2E, non lancé).
- Lancer : `timeout 150 flutter test test/ui/widgets/category_icons_test.dart test/ui/screens/add/new_category_sheet_test.dart test/application/import_legacy_backup_test.dart` ; E2E : `just e2e-file new_category_test.dart`
- En échec : 3 fichiers de test, dont 1 test de `import_legacy_backup_test.dart` ; le reste ne compile pas encore (symbole manquant `categoryIconGroups`).
  - `category_icons_test.dart` (4 tests) — `categoryIconGroups` n'existe pas.
  - `new_category_sheet_test.dart` (tous les tests du fichier, dont 5 nouveaux) — `categoryIconGroups` n'existe pas (échec de compilation du fichier).
  - `import_legacy_backup_test.dart` : « every icon of the old app maps to its own icon » — `cafe` donne `restaurant` au lieu de `cafe`, etc.
  - E2E `new_category_test.dart` « icône Animaux » — pas de `Key('category.icon.animaux')` (non lancé).

### Contrat attendu par les tests

API publique de `lib/ui/widgets/category_icons.dart` :

- `class CategoryIconGroup { final String id; final List<String> iconIds; }` et `const List<CategoryIconGroup> categoryIconGroups` (remplace `categoryIconChoices`), dans cet ordre, ids de groupe : `quotidien`, `maison`, `transport`, `sante`, `loisirs`, `famille`, `argent`, `divers`.
- `categoryIcon(String id)` : tous les ids ci-dessous, plus les anciens (12 anciens + `cart`, `home`, `car`, `fork`, `ticket`, `repeat`, `heart`, `dots`, `wallet`, `undo`, `plus`) gardent leur `IconData` actuel ; `animaux` = `Icons.pets_rounded` ; id inconnu = `Icons.label_rounded`. Aucun nouvel id ne retombe sur `label_rounded`.
- Ids par groupe (ordre du spec) :
  - quotidien : courses, restaurant, cafe, bar, boulangerie, tabac
  - maison : maison, loyer, energie, eau, internet, telephone, meubles, bricolage, jardin, menage
  - transport : voiture, carburant, parking, train, bus, velo, avion, taxi
  - sante : sante, pharmacie, sport, beaute, coiffeur
  - loisirs : loisirs, cinema, musique, jeux, livres, voyage, vacances, sorties
  - famille : famille, enfants, bebe, animaux, cadeau, amis, anniversaire
  - argent : salaire, banque, epargne, investissement, impots, assurance, remboursement, dons, abonnements, frais
  - divers : vetements, electronique, education, travail, autre

Sélecteur : une `Key('category.icon.<id>')` par icône, posée sur le widget cible (>= 48 x 48, porte le `Semantics`/tooltip avec le libellé localisé non vide, et `Semantics(selected: true)` pour l'icône choisie, y compris à la réouverture en modification) ; la zone qui contient les groupes défile (`ensureVisible` doit marcher). Titres de groupe en `Text` : fr `Quotidien`, `Maison`, `Transport`, `Santé et soin`, `Loisirs`, `Famille et proches`, `Argent`, `Divers` ; en `Daily`, `Home`, `Transport`, `Health and care`, `Leisure`, `Family and friends`, `Money`, `Other`. Tooltips épinglés : `animaux` = fr `Animaux` / en `Pets` ; `boulangerie` = `Boulangerie` / `Bakery` ; `impots` = `Impôts` / `Taxes`. Les libellés des 12 anciens ids sont inchangés.

`_legacyIcon` : products→courses, cafe→cafe, transport→transport, home→maison, present→cadeau, heart→sante, sport→sport, family→famille, education→education, travels→voyage, bank→banque, investing→investissement, prepaid→frais, clothes→vetements, green_energy→energie, friends→amis, chandelier→sorties, purse→epargne, electronics1→electronique, return→remboursement, repairs→bricolage, other→autre.

## Green

- Fichiers : lib/ui/widgets/category_icons.dart, lib/ui/widgets/new_category_sheet.dart, lib/application/import.dart, lib/ui/screens/add/category_grid.dart, lib/ui/screens/dashboard/home_screen.dart, lib/l10n/app_fr.arb, app_en.arb (+ l10n générés)
- Changement : `categoryIconGroups` (8 groupes, 60 icônes) et `categoryIcon` étendu ; sélecteur à zone défilante de 120 dp (titres de groupe, `Semantics` + `Tooltip`, cibles 48 dp, `Key('category.icon.<id>')`) ; libellés fr/en ; `_legacyIcon` complet. La grille de l'écran Ajout défile jusqu'à la catégorie sélectionnée ; l'accueil passe de `ListView` à `SingleChildScrollView` + `Column` (sections toutes construites, nécessaire au test « animaux sur l'accueil »).
- Suite : 584 réussis / 0 échoué (baseline 574) ; lint propre ; E2E non lancé.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/screens/dashboard/home_screen.dart:44 — `ListView` -> `SingleChildScrollView` + `Column` : hors ticket, mais sans risque de performance. Les sections sont bornées quelle que soit la taille de l'historique (`topCategories` 4, `recent` 6, `upcoming` limité au mois ; `month_summary.dart:180-182`), donc U03 / mois passés n'y change rien. À garder ; réindenter le diff est du bruit mais inévitable. Si on veut un diff minimal, on aurait pu faire défiler dans le test.
  - lib/ui/screens/add/category_grid.dart:30-55 — défilement vers la catégorie choisie : comportement non demandé (le ticket demande seulement l'affichage), mais utile (nouvelle catégorie hors champ) et borné (post-frame, `mounted`/`hasClients`, un seul `jumpTo`). Acceptable ; à noter dans le commit. Écriture de `_columnWidth`/`_viewport` dans `build` : tolérable, à surveiller.
  - lib/ui/widgets/new_category_sheet.dart:90 — `'transport'` figure à la fois comme id d'icône ancien et id de groupe ; OK, mais `_ => id` expose un id brut si un id est oublié (le test d'unicité/complétude le couvre).
  - Zone d'icônes à 120 dp : peu de lignes visibles (2 à 3) pour 60 icônes ; à valider à l'E2E / sur appareil.

## Answer

`categoryIconGroups` (`lib/ui/widgets/category_icons.dart`) : 60 icônes Material en 8 groupes (Quotidien, Maison, Transport, Santé et soin, Loisirs, Famille et proches, Argent, Divers), ids français sans accents ; `categoryIcon` connaît tous les nouveaux ids et garde les anciens (`cart`, `home`, `car`, `fork`…). Sélecteur (`new_category_sheet.dart`, Nouvelle catégorie et Modifier) : zone défilante de 120 dp, titre par groupe, cibles de 48 dp avec `Tooltip` et `Semantics`, `Key('category.icon.<id>')`. Libellés des icônes et des groupes en fr / en. `_legacyIcon` (`lib/application/import.dart`) couvre les 22 icônes de l'ancienne app. Hors ticket mais justifié par les tests : la grille de catégories de l'écran Ajout défile jusqu'à la catégorie choisie ; l'accueil passe de `ListView` à `SingleChildScrollView` + `Column` (sections bornées : 4 catégories, 6 récentes, échéances du mois). Vérifié : 10 nouveaux tests, `just test-summary` 584 verts, lint propre, `just e2e-summary` 28 verts. La hauteur de la zone d'icônes (120 dp, 2 à 3 lignes visibles) reste à juger sur l'appareil.
