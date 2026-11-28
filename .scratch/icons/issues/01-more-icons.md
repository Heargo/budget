# Plus d'icônes de catégorie, en groupes

Status: ready-for-agent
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
