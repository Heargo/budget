# Feuille Nouvelle catégorie

Status: ready-for-agent
Type: task
Blocked by: S01
UI: oui

Spec: `../spec.md` (Feuille Nouvelle catégorie)

## À faire

- Feuille réutilisable (ouverte depuis Ajout ; Réglages l'utilisera en R01), jeu de 12 icônes (`lib/ui/theme/category_icons.dart` : courses, restaurant, transport, maison, vacances, voyage, cadeau, vêtements, énergie, éducation, travail, loisirs).
- Couleur personnalisée : sélecteur de couleur (roue ou grille de teintes + clarté) dans une petite boîte de dialogue ; la pastille arc-en-ciel montre la couleur choisie.
- Budget : champ numérique libre (virgule ou point), vide = aucun.
- Création : la catégorie est enregistrée et sélectionnée dans l'écran Ajout.

## Critères d'acceptation

- [ ] Créer « Vacances », dépense, icône soleil, couleur palette 4, budget « 150,5 » → catégorie en base avec budget 15 050 centimes et `ColorRef.palette(3)`, sélectionnée dans la grille.
- [ ] Couleur personnalisée `#FF8800` → `ColorRef.custom(0xFFFF8800)`.
- [ ] Nom vide → « Donnez un nom à la catégorie », rien n'est créé.
- [ ] Une catégorie de revenu n'a pas de champ budget.
- [ ] Changer de palette change la couleur affichée d'une catégorie `palette(i)` mais pas d'une `custom`.
- [ ] E2E : créer une catégorie depuis Ajout et enregistrer une dépense dedans.
