# Feuille Nouvelle catégorie

Status: resolved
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

## Baseline

`just test-summary` (develop, après S01) : 99 passed, 0 failed.

## Seams

- **Cas d'usage `createCategory` + `categoriesProvider` en flux** dans un `ProviderContainer` (base démo en mémoire) : attrape l'écriture (type, nom, icône, `ColorRef` palette ou custom, budget en centimes depuis « 150,5 ») et la mise à jour du flux de catégories (reprise de la review S01 : les catégories doivent être vues dès leur création) ; rate l'UI.
- **Écran Ajout + feuille Nouvelle catégorie montés par `pumpApp`** : attrape « + Nouvelle », le formulaire (nom, icône, couleur palette/personnalisée, budget libre seulement pour une dépense), le message « Donnez un nom à la catégorie », la catégorie créée sélectionnée dans la grille, et la couleur affichée qui suit la palette pour `palette(i)` mais pas pour `custom` ; rate l'app complète.
- **E2E `integration_test/new_category_test.dart`** : créer une catégorie depuis Ajout puis enregistrer une dépense dedans.

## Red

- Fichiers de test : `test/application/create_category_test.dart`, `test/ui/screens/add/new_category_sheet_test.dart`, `integration_test/new_category_test.dart`
- Lancer : `flutter test test/application/create_category_test.dart test/ui/screens/add/new_category_sheet_test.dart` ; E2E : `xvfb-run -a flutter test integration_test/new_category_test.dart -d linux` (non exécutable ici ; `flutter analyze` le valide, il ne référence aucun symbole manquant)
- API attendue (à créer) :
  - `lib/application/categories.dart` : `Future<Category> createCategory(Ref ref, {required CategoryType type, required String name, required String iconId, required ColorRef colorRef, String? monthlyBudget})`. `monthlyBudget` est la saisie brute (« 150,5 » ou « 150.5 », vide ou null = aucun) convertie en centimes ; le cas d'usage génère l'id (uuid), écrit via `categoryRepositoryProvider` et renvoie la `Category` créée. Le test passe un `Ref` via `Provider<Ref>((ref) => ref)`.
  - `categoriesProvider` (`lib/application/entry.dart`) devient un `StreamProvider<List<Category>>` (un `.future` doit rester lisible) : une catégorie créée y apparaît sans invalidation.
  - Ids d'icône en minuscules sans accent d'après les noms du ticket : `courses`, `restaurant`, `transport`, `maison`, `vacances`, `voyage`, `cadeau`, `vetements`, `energie`, `education`, `travail`, `loisirs` (les tests n'en exigent que `vacances` et `travail`).
  - UI : « + Nouvelle » ouvre un `BottomSheet` (titre « Nouvelle catégorie », segment Dépense/Revenu, champ « Nom », section « Icône » et tooltips FR, section « Couleur » avec « Couleur 1 »…« Couleur 8 » et « Couleur personnalisée » ouvrant un dialogue avec champ « Code couleur » acceptant `#FF8800` et bouton « OK », champ « Budget mensuel » absent pour Revenu, bouton « Créer la catégorie », message « Donnez un nom à la catégorie » dans la feuille qui reste ouverte). Après création la feuille se ferme et la catégorie est sélectionnée dans Ajout.
  - Le test de palette lit la couleur du premier `Container` descendant du `Column` ancêtre du nom dans la `GridView` des catégories (structure actuelle de `_CategoryTile`) ; la couleur du cercle d'une tuile non sélectionnée doit être `palette.resolve(colorRef)`.
- En échec : 11 tests unitaires/widget + 1 E2E
  - create_category_test.dart (5 tests, fichier non compilable) : vacances 15 050 centimes + palette(3), couleur custom, budget virgule/point/vide, revenu sans budget, flux `categoriesProvider` — `lib/application/categories.dart` et `createCategory` n'existent pas.
  - new_category_sheet_test.dart (6 tests) : formulaire de la feuille, création Vacances sélectionnée (dépense enregistrée dedans), couleur personnalisée `#FF8800`, nom vide, revenu sans champ budget, palette vs custom — « + Nouvelle » n'ouvre aucune feuille.
  - E2E (1 test, non exécuté) : même cause que ci-dessus.

## Green

- Fichiers : `lib/application/categories.dart`, `lib/application/entry.dart`, `lib/data/db/database.dart`, `lib/ui/screens/add/new_category_sheet.dart`, `lib/ui/screens/add/add_screen.dart`, `lib/ui/widgets/category_icons.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `createCategory` (id uuid, budget « 150,5 » → centimes, revenu sans budget) ; `categoriesProvider`, `accountsProvider` et `accountBalanceProvider` en `StreamProvider.autoDispose` (soldes à jour après un enregistrement) ; feuille Nouvelle catégorie (segment noir, Nom, 12 icônes 44 px, 8 pastilles + arc-en-ciel avec dialogue « Code couleur », budget « € / mois », bouton noir) ouverte par « + Nouvelle », la catégorie créée est sélectionnée dans Ajout. `AppDatabase` passe `closeStreamsSynchronously: true` : sans cela, les flux vivants bloquaient `db.close()` au teardown de `pumpApp` (fake async), `pumpApp` non modifié.
- Suite : 110 réussis, 0 échoué (baseline 99 + 11 rouges) ; `just lint` propre ; aucun fichier de test modifié. E2E non exécuté.
- Questions ouvertes : le ticket cite `lib/ui/theme/category_icons.dart`, le fichier existant est `lib/ui/widgets/category_icons.dart` (étendu sur place) ; créer un revenu depuis Ajout bascule l'écran sur Revenu.

## Review

- Verdict : fix first → ship après correction par l'orchestrateur
- Must fix : couleur d'erreur en dur dans `new_category_sheet.dart` → token `Palette.negative` (corrigé).
- Consider (corrigés) : `_creating` remis à `false` dans un `finally` ; `parseBudgetCents` par regex et calcul en entiers (plus de `1e3`, `Infinity`, ni d'arrondi flottant).
- Consider (restants) : le test de palette lit la structure interne d'une tuile (donner une `Key` au cercle quand on y retouchera) ; motif `useCaseRefProvider` à formaliser si R01 le réutilise.

## Answer

- Feuille Nouvelle catégorie (dépense/revenu, nom, 12 icônes, 8 couleurs de palette + couleur personnalisée par code hexadécimal, budget libre), cas d'usage `createCategory`, catégorie créée sélectionnée dans Ajout.
- Comptes, catégories et soldes en `StreamProvider.autoDispose` (fin des données périmées signalées en S01) ; `closeStreamsSynchronously: true` sur la connexion Drift pour que les flux se ferment sans timer.
- Vérifié : 110 tests passés (baseline 99), lint propre. E2E écrit, non exécuté (pas de `ninja`).
