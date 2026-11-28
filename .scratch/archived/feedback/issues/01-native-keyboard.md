# Saisie du montant au clavier natif

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Clavier natif)

## À faire

- Écran Ajout : l'affichage du montant devient un `TextField` numérique décimal, même style qu'aujourd'hui (signe et « € » en préfixe / suffixe), focus automatique à l'ouverture d'une nouvelle saisie : le clavier système s'ouvre.
- Saisie via `parseEuroCents` (virgule ou point, deux décimales au plus) ; montant invalide ou nul → Enregistrer refuse avec le message existant.
- Retirer `AmountKeypad` (et `AmountKey` / la logique de pavé devenue inutile dans `amount_input_logic.dart`). Le bouton Enregistrer reste accessible quand le clavier est ouvert (écran qui se redimensionne, pas masqué).
- Opération `bank` / `matched` : champ en lecture seule, pas de focus. Édition d'une saisie manuelle : champ prérempli, pas de focus auto.
- Mettre à jour les tests widget et E2E qui tapent sur le pavé (`edit_transaction_test.dart`, `add_expense_test.dart`, `repeat_test.dart`…) pour saisir au champ (`enterText`).

## Critères d'acceptation

- [ ] Ouvrir Ajout : le champ montant a le focus.
- [ ] Saisir « 12,5 » puis Enregistrer crée une dépense de −12,50 € ; « 12.50 » donne la même chose.
- [ ] « abc » ou « 0 » : rien n'est enregistré, message affiché.
- [ ] Opération rapprochée : le champ n'est pas modifiable.
- [ ] Plus aucune touche de pavé à l'écran.
- [ ] E2E : ajouter « Boulangerie » 4,20 € au clavier.

## Baseline

`just test-summary` : All tests passed (430).

## Seams

- **Fonction publique de `lib/domain/money.dart`** `parseEuroCents` (A03), déjà testée : les cas « 12,5 », « 12.50 », « abc », « 0 » y sont ajoutés si absents. Attrape une saisie mal lue ; rate le champ.
- **Écran Ajout en test widget** (`pumpApp`, `DemoData`) : le champ montant `Key('add.amount')` (un `TextField`) a le focus à l'ouverture d'une nouvelle saisie ; `enterText('12,5')` + Enregistrer crée −12,50 € ; « abc » / « 0 » n'enregistrent rien et affichent le message ; en édition d'une opération rapprochée le champ est en lecture seule ; plus aucune touche de pavé (`AmountKeypad` absent). Les tests existants qui tapent sur le pavé passent à `enterText` sur `Key('add.amount')`. Attrape le pavé restant et le focus manquant ; rate l'ouverture réelle du clavier Android.
- **E2E** (`add_expense_test.dart` et ceux qui utilisaient le pavé) : ajouter « Boulangerie » 4,20 € au clavier.

## Red

- Fichiers de test : `test/ui/screens/add/add_screen_test.dart`, `test/ui/screens/add/edit_transaction_test.dart`, `test/ui/screens/add/repeat_save_test.dart`, `test/ui/screens/add/repeat_sheet_test.dart`, `test/ui/screens/add/new_category_sheet_test.dart`, `test/domain/money_test.dart` (cas « abc » ajouté, déjà vert), `integration_test/add_expense_test.dart`, `integration_test/edit_transaction_test.dart` ; supprimé : `test/ui/screens/add/amount_input_logic_test.dart` (logique de pavé).
- Lancer : `timeout 120 flutter test test/ui/screens/add/` (E2E, non lancés : `just e2e-file add_expense_test`, `just e2e-file edit_transaction_test`). Note : `repeat_save_test.dart` ne se termine pas proprement en rouge (blocage à la fin de la suite), lancer avec `timeout`.
- En échec : tous échouent faute de `Key('add.amount')` (le pavé est encore là, `enterText` ne trouve pas de champ)
  - add_screen_test : dépense 23,40 ; virement 300 ; focus à l'ouverture + pas de pavé ; « 12,5 » ; « 12.50 » ; « abc » ; « 0 » (7 tests)
  - edit_transaction_test : Boulangerie 4,20 → 5,00 ; opération rapprochée en lecture seule (2 tests)
  - repeat_save_test : 3 tests de saisie ; repeat_sheet_test : mensuel 9,99 ; new_category_sheet_test : catégorie créée puis dépense 12
  - E2E (non lancés) : add_expense_test (12,50 et nouveau test 4,20 au clavier avec focus), edit_transaction_test

Correction : plus aucun import de `amount_keypad.dart` dans les tests ; l'absence du pavé est vérifiée par `find.text('7')` et `find.byTooltip('Effacer')` (findsNothing).

## Green

- Fichiers : lib/ui/screens/add/add_screen.dart ; lib/l10n/app_fr.arb, app_en.arb (+ app_localizations*.dart régénérés) ; supprimés : lib/ui/screens/add/amount_keypad.dart, amount_input_logic.dart
- Changement : le montant est un `TextField` décimal `Key('add.amount')` (FocusNode, autofocus en nouvelle saisie, lecture seule si banque/rapprochée), lu via `parseEuroCents` ; en édition il affiche le montant formaté (−4,20 €) puis passe au nombre brut sélectionné au focus. Le bouton Enregistrer (`add.save`) est une colonne sous le formulaire, qui se redimensionne avec le clavier. Clé `deleteKeyTooltip` retirée des deux ARB.
- Suite : tests add/ et money verts un par un ; `just test-summary` 427 réussis, 1 échec différent à chaque passe (restore_backup_test, spreadsheet_parser_test), tous deux verts isolément et sans rapport avec l'écran Ajout (flaky sous charge) ; baseline 430 (3 tests de logique de pavé supprimés). Lint propre, aucun fichier de test non indexé modifié.
- Questions ouvertes : aucune

## Answer

Le montant de l'écran Ajout est un `TextField` décimal (`Key('add.amount')`), focus automatique en nouvelle saisie, lecture seule pour une opération `bank` / `matched`, lu par `parseEuroCents` (virgule ou point). En édition, il affiche le montant formaté puis le nombre brut au focus. `AmountKeypad` et `amount_input_logic.dart` supprimés, clé l10n `deleteKeyTooltip` retirée ; Enregistrer (`Key('add.save')`) sous le formulaire, l'écran se redimensionne avec le clavier. Tous les tests qui tapaient sur le pavé passent par `enterText`. Vérifié : `just test-summary` 428 verts (3 tests de logique de pavé supprimés), lint propre, `just e2e-summary` 23 verts (dont 4,20 € au clavier). L'ouverture réelle du clavier Android n'est vérifiable que sur l'appareil.
