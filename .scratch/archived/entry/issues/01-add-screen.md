# Écran Ajout : dépense, revenu, virement

Status: resolved
Type: task
Blocked by: F02, M01
UI: oui

Spec: `../spec.md`

## À faire

- `lib/ui/screens/add/` : écran du spec sans la feuille Répétition (la ligne Répétition affiche « Une seule fois » et est inactive jusqu'à S02).
- Logique du pavé dans `amount_input_logic.dart` (pure).
- Cas d'usage `addTransaction` / `addTransfer` (application).
- Feuille Compte.

## Critères d'acceptation

- [ ] Logique du pavé : `1`,`2`,`,`,`5`,`0`,`7` → « 12,50 » ; effacer ; « , » seul → « 0, ».
- [ ] Test widget : Dépense 23,40 en Courses sur Compte courant → la base contient une transaction −2 340 centimes, source manual, catégorie Courses.
- [ ] Test widget : Virement 300 de Courant vers Livret A → deux transactions ±30 000 liées ; la feuille Vers ne propose pas Compte courant.
- [ ] Test widget : Revenu affiche les catégories de revenu ; montant vide → message « Saisissez un montant », rien n'est écrit.
- [ ] E2E : depuis l'accueil, « + », saisir 12,50 Restaurants, Enregistrer → retour à l'accueil.

## Baseline

`just test-summary` (develop, 2e6e28a) : 87 passed, 0 failed.

## Seams

- **`lib/ui/screens/add/amount_input_logic.dart`** (fonction pure d'édition du montant) : attrape les règles du pavé (2 décimales, 8 caractères, virgule unique, effacer, « , » seul → « 0, ») ; rate l'écran.
- **Écran Ajout monté par `pumpApp`** (base démo en mémoire) : attrape le parcours dépense / revenu / virement par ce que voit et touche l'utilisateur, les catégories selon le type, la feuille Compte (et l'exclusion du compte « Depuis » dans « Vers »), le message montant vide, et l'effet en base (transactions écrites) ; rate l'app complète.
- **E2E `integration_test/add_expense_test.dart`** : attrape le parcours accueil → « + » → 12,50 Restaurants → Enregistrer → retour accueil ; rate les cas d'erreur.

## Red

- Fichiers de test : `test/ui/screens/add/amount_input_logic_test.dart`, `test/ui/screens/add/add_screen_test.dart`, `integration_test/add_expense_test.dart`
- Lancer : `flutter test test/ui/screens/add/amount_input_logic_test.dart test/ui/screens/add/add_screen_test.dart` ; E2E : `xvfb-run -a flutter test integration_test/add_expense_test.dart -d linux` (non exécuté ici, pas de ninja ; `flutter analyze integration_test` passe)
- API pure attendue dans `lib/ui/screens/add/amount_input_logic.dart` : `String applyKey(String current, AmountKey key)`, `AmountKey.digit(int)`, `AmountKey.comma`, `AmountKey.delete`, `int? amountToCents(String)` (« 12,50 » → 1250, « » → null)
- En échec : 12 tests (+ 1 E2E non exécuté)
  - amount_input_logic_test.dart (8 tests, un seul échec de compilation) — `amount_input_logic.dart` n'existe pas : `applyKey`, `AmountKey`, `amountToCents` manquants
  - dépense 23,40 en Courses sur Compte courant — pas de segment « Dépense » (écran provisoire)
  - virement 300 Courant → Livret A, feuille Vers sans Compte courant — pas de segment « Virement »
  - Revenu affiche les catégories de revenu — pas de « Catégorie de dépense » / segment « Revenu »
  - montant vide → « Saisissez un montant », rien écrit — pas de bouton « Enregistrer »
  - E2E add_expense_test — même cause (écran provisoire), non exécuté
- Suite hors nouveaux fichiers : 87 passed, 0 failed (baseline inchangée)

## Green

- Fichiers : lib/application/entry.dart, lib/ui/screens/add/{add_screen,account_sheet,amount_input_logic}.dart, lib/ui/widgets/category_icons.dart, lib/ui/theme/palettes.dart (`Palette.resolve`), lib/ui/shell.dart (préchargement comptes/catégories), lib/l10n/*.arb + généré ; ancien lib/ui/screens/add_screen.dart supprimé
- Changement : écran Ajout (segment, montant 34 px, grille 4×2 défilante, lignes Compte/Depuis/Vers/Répétition inactive, pavé 3×4, Enregistrer, snack-bar), feuille Compte, cas d'usage `addTransaction`/`addTransfer`, logique pure du pavé. Mise en page à deux colonnes si largeur ≥ 640 (formulaire + pavé), pour tenir dans la fenêtre 800×600 des tests. Comptes/catégories lus en instantané (`_snapshot`, annulation non attendue) : un abonnement Drift vivant bloque `db.close()` en teardown sous fake async.
- Suite : 99 réussis, 0 échoué (baseline 87 + 12 nouveaux) ; lint propre ; E2E non exécuté (pas de ninja)
- Questions ouvertes : « + Nouvelle » est affiché mais inactif (S03) ; aucun test modifié

## Review

- Verdict : ship
- Must fix : aucun
- Consider : providers comptes/catégories/soldes en `FutureProvider` jamais invalidés (à passer en flux avec S03) ; seuil 640 px (deux colonnes) assumé comme mise en page tablette/desktop ; pas de garde contre le double appui sur Enregistrer ni de message quand il n'y a qu'un compte pour un virement ; affichage du montant en format FR en dur ; fichier `add_screen.dart` long (pavé et grille à extraire) ; pas de test d'écriture d'un revenu.

## Answer

- Écran Ajout complet (dépense, revenu, virement), pavé pur `applyKey`/`amountToCents`, feuille Compte, cas d'usage `addTransaction`/`addTransfer`, snack-bar « Opération enregistrée ».
- Vérifié : 99 tests passés (baseline 87), lint propre, review ship. E2E écrit, non exécuté (pas de `ninja`).
- Les remarques `Consider` sont reprises par S03 (providers en flux) et S04 (format du montant, garde du bouton).
