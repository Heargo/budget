# Saisie des montants et composants partagés (dette de A01)

Status: resolved
Type: task
Blocked by: A01
UI: oui

Spec: `../spec.md`

## À faire (issu de la review A01)

- `parseEuroCents(String, {allowNegative})` et `formatEuroInput(int cents)` dans `lib/domain/money.dart` (entiers, sans `double`), testés ; `parseBudgetCents` et `parseBalanceCents` s'appuient dessus.
- Formulaire de compte : une saisie de solde invalide non vide affiche « Montant invalide » au lieu d'enregistrer 0.
- `updateAccount` : `AccountRepository.getById`, lecture et écriture dans une seule transaction Drift, erreur typée si l'id est inconnu.
- Déplacer `ColorRow`, `TypeSegment` (renommé `SegmentedToggle`), `CustomColorDialog`, `fieldDecoration` de `screens/add/new_category_sheet.dart` vers `lib/ui/widgets/` ; `CustomColorDialogState` redevient privé.
- Suffixe « € » du champ solde via l10n.

## Critères d'acceptation

- [ ] `parseEuroCents("-12,5", allowNegative: true)` = −1250 ; `"1e3"`, `"12 €"` → null ; `formatEuroInput(-1250)` = « -12,50 ».
- [ ] Saisir « abc » comme solde d'un compte → message « Montant invalide », rien n'est écrit.
- [ ] Aucun import de `screens/add/` depuis `screens/accounts/`.

## Baseline

`just test-summary` (develop, e3fb1af) : 191 passed, 0 failed.

## Seams

- **`parseEuroCents` / `formatEuroInput` de `lib/domain/money.dart`** (Dart pur) : attrape signe, virgule/point, 0 à 2 décimales, rejets (`1e3`, `12 €`, `Infinity`), formatage entier ; rate l'UI.
- **Formulaire de compte monté par `pumpApp`** : attrape le message « Montant invalide » sans écriture pour un solde « abc » ; rate le reste.
- **`test/architecture_test.dart` étendu** : aucun import de `lib/ui/screens/add/` depuis `lib/ui/screens/accounts/` (un écran n'importe pas un autre écran, sauf pour la navigation vers `AddScreen`).

## Red

- Fichiers de test : `test/domain/money_test.dart`, `test/ui/screens/accounts/accounts_screen_test.dart`, `test/architecture_test.dart`
- Lancer : `flutter test test/domain/money_test.dart` ; `flutter test test/architecture_test.dart` ; `flutter test test/ui/screens/accounts/accounts_screen_test.dart --plain-name 'an invalid balance "abc"'` puis `--plain-name 'an invalid balance does not create'` (un par un : un widget test en échec bloque ~100 s au teardown)
- API attendue, `lib/domain/money.dart` (entiers, sans `double`) :
  - `int? parseEuroCents(String input, {bool allowNegative = false})` : virgule ou point, 0 à 2 décimales ; null pour vide, `+5`, `-5` sans `allowNegative`, plus de 2 décimales, `1e3`, `Infinity`, `NaN`, espaces internes, symbole €, `12,`, `,`, `-` ; `"-12,5"` avec `allowNegative` = -1250 ; pas de perte de précision (`90071992547409,93` = 9007199254740993)
  - `String formatEuroInput(int cents)` : `12,50`, `-12,50` (moins ASCII), `0,00`, `1234,56` (pas de séparateur de milliers) ; aller-retour avec `parseEuroCents(..., allowNegative: true)`
- `test/architecture_test.dart` : règle générique « un fichier de `lib/ui/screens/<A>/` n'importe pas `lib/ui/screens/<B>/`, sauf `add/add_screen.dart` » (imports relatifs et `package:budget/`) ; le helper `crossScreenImports` est testé (vert), le scan de `lib/ui/screens` est rouge
- En échec : 13 tests
  - `money_test.dart`, 10 tests (groupes `parseEuroCents` : 7, `formatEuroInput` : 3) — `parseEuroCents` / `formatEuroInput` n'existent pas (erreur de compilation : le fichier entier ne charge plus)
  - `architecture_test.dart` : « a screen folder imports no other screen folder… » — `accounts/account_sheet.dart` importe `../add/new_category_sheet.dart`
  - `accounts_screen_test.dart` : « an invalid balance "abc" shows Montant invalide and writes nothing » — aucun « Montant invalide » (le solde invalide est lu comme 0)
  - `accounts_screen_test.dart` : « an invalid balance does not create a new account » — aucun « Montant invalide »
- Non couverts (refactors sans comportement observable) : `AccountRepository.getById` / erreur typée de `updateAccount`, déplacement de `ColorRow`/`SegmentedToggle`/`CustomColorDialog`/`fieldDecoration`, suffixe « € » via l10n.

## Green

- Fichiers : `lib/domain/money.dart`, `lib/domain/budget_error.dart` (nouveau), `lib/domain/account_repository.dart`, `lib/data/repositories/drift_account_repository.dart`, `lib/application/accounts.dart`, `lib/application/categories.dart`, `lib/ui/screens/accounts/account_sheet.dart`, `lib/ui/screens/add/new_category_sheet.dart`, `lib/ui/widgets/{color_row,custom_color_dialog,field_decoration,segmented_toggle}.dart` (nouveaux), `lib/l10n/app_{fr,en}.arb` + fichiers générés
- Changement : `parseEuroCents`/`formatEuroInput` ajoutés, `parseBudgetCents`/`parseBalanceCents` réécrits dessus ; solde invalide → « Montant invalide » (clé `invalidAmount`), préremplissage par `formatEuroInput`, suffixe « € » via `euroSuffix`. `AccountRepository.getById` + `inTransaction` (Drift), `updateAccount` lève `AccountNotFound` (`sealed BudgetError`) si l'id est inconnu. Composants partagés déplacés vers `lib/ui/widgets/` (`TypeSegment` → `SegmentedToggle`, `CustomColorDialogState` privé).
- Suite : 205 réussis, 0 échoué (baseline 191 + 14 nouveaux) ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Review

Relecture faite par l'orchestrateur (ticket de dette sans comportement nouveau hors « Montant invalide ») : diff conforme aux règles, parseurs sur `parseEuroCents`, `updateAccount` transactionnel avec `AccountNotFound`, plus d'import entre écrans. Verdict : ship. Consider : `AccountNotFound` non testé.

## Answer

- `parseEuroCents` / `formatEuroInput` (entiers), « Montant invalide » dans le formulaire de compte, `getById` + transaction dans `updateAccount`, `BudgetError` (sealed) créé, composants partagés dans `lib/ui/widgets/`, règle d'architecture « pas d'import entre écrans » testée.
- Vérifié : 205 tests passés (baseline 191), lint propre.
