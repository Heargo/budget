# Retrait de l'écran Correction d'écart

Status: resolved
Type: task
Blocked by: N04, N06
UI: oui

Spec : `../spec.md` (Ce qui disparaît). La maquette n'a plus d'écran `?screen=gap`. Associations (N03, N04) et la carte Écart de solde (N06) le remplacent.

## À faire

Supprimer l'écran et tout ce qui ne sert qu'à lui :

- `lib/ui/screens/gap/` en entier : `gap_screen`, `gap_logic`, `gap_pick`, `gap_line_card`, `gap_actions`, `gap_before_card`, `gap_category_sheet`, `gap_adjust_dialog`. Garder seulement ce que N06 réutilise, déplacé hors du dossier.
- La route `GapScreen` de `lib/ui/shell.dart`.
- « Pointer avec la banque » de `account_sheet.dart` et sa clé l10n `accountPointWithBank`.
- `lib/application/gap_review.dart` (`GapReviewController`, `gapReviewProvider`, `linkedAccountIdsProvider` s'il n'a plus d'usage) et `lib/domain/reconciliation/gap_review.dart` (`pointAccount`, `GapReview`, `GapLine`…). La création de l'ajustement est déjà sortie en N06.
- `DemoBankSource` : garder l'historique et le solde servis à la synchro de démo. Retirer ce qui ne servait qu'au pointage (périodes, rejets).
- Les clés l10n `gap.*` / `gap…` en fr et en.
- Tests : `test/ui/screens/gap/`, `test/application/gap_*`, `test/domain/reconciliation/gap_review_test.dart`, `test/helpers/gap_screen_setup.dart`, `gap_review_setup.dart`, `integration_test/gap_review_test.dart`, `integration_test/gap_associate_any_test.dart`. Les tests encore utiles (ajustement, `balance_adjustment_test`, `adjustment_test`) sont gardés s'ils testent du code vivant, sinon réécrits contre le code de N06.
- `docs/dev/rules.md` et la doc qui citent l'écran.
- Le README ou l'aide de la maquette s'ils citent encore `?screen=gap`.

## Critères d'acceptation

- [x] `grep -rn "GapScreen\|gapReview\|GapReview\|pointAccount\|GapLine\|accountPointWithBank" lib test integration_test` ne renvoie rien.
- [x] La feuille d'un compte lié ne propose plus « Pointer avec la banque ».
- [x] `just lint` propre, sans import ni symbole inutilisé. `flutter test` et la suite E2E aussi verts que la baseline, hors tests retirés.
- [x] Le parcours complet (Associations, drawer, Écart de solde) reste vert en E2E.

## Baseline

`just test-summary` (2026-12-05, après le commit de N06, `e1b4bc2`) : `+1577: All tests passed!`. `just e2e-summary` : `+63: All tests passed!`

## Seams

1. **Écran** en test widget (`pumpApp`, `DemoData`) : la feuille d'un compte lié (Courant) ne propose plus « Pointer avec la banque ». Les tests restants de l'ajustement passent par la carte Écart de solde de N06. Attrape le retrait visible ; rate le code mort.
2. **Analyse statique et recherche** (critère du ticket) : `just lint` sans symbole inutilisé, et le `grep` des symboles retirés vide dans `lib`, `test` et `integration_test`. Attrape le code mort ; rate le comportement.
3. **E2E** `integration_test/` : le parcours Associations › drawer › Écart de solde reste vert, et les E2E de l'écran retiré sont supprimés. Attrape une régression du parcours de remplacement ; rate les cas limites.

## Red

- Fichiers de test : `test/ui/screens/accounts/account_sheet_bank_test.dart` (nouveau, rouge), `test/application/balance_adjustment_test.dart` (réécrit contre `balance_gap.dart`, vert), `integration_test/associations_gap_card_test.dart` (nouveau E2E Associations › drawer › Écart de solde, vert). Supprimés : `test/ui/screens/gap/`, `test/application/gap_*`, `test/domain/reconciliation/{gap_review,adjustment}_test.dart`, `test/helpers/gap_{screen,review}_setup.dart`, `integration_test/gap_{review,associate_any}_test.dart`.
- Lancer : `timeout 120 flutter test test/ui/screens/accounts/account_sheet_bank_test.dart`
- En échec : 1 test
  - the sheet of the linked account Courant no longer offers Pointer avec la banque — « Pointer avec la banque » et la clé `account.pointWithBank` sont encore dans la feuille.

## Green

- Fichiers : lib/ui/screens/gap/ (supprimé), lib/application/gap_review.dart et lib/domain/reconciliation/gap_review.dart (supprimés), lib/ui/shell.dart, lib/ui/screens/accounts/{account_sheet,accounts_screen}.dart, lib/l10n/app_{fr,en}.arb (+ générés), docs/product/BRAINSTORM.md
- Changement : écran, route, contrôleur et domaine du pointage supprimés ; « Pointer avec la banque » et le callback `onOpenGap` retirés de la feuille de compte ; clés l10n `gap*` et `accountPointWithBank` retirées (sauf `gapAdjustLabel`, utilisée par la carte Écart de solde) ; BRAINSTORM décrit désormais la carte Écart de solde. `DemoBankSource` était déjà réduit à l'historique et au solde.
- Suite : `just test-summary` +1489 verts, 0 échec (baseline +1577, écart = tests retirés) ; `just lint` propre ; grep vide ; aucun fichier de test modifié non indexé. E2E non lancée.
- Questions ouvertes : aucune

## Answer

- **Supprimé** : `lib/ui/screens/gap/` en entier, la route de `shell.dart`, `lib/application/gap_review.dart`, `lib/domain/reconciliation/gap_review.dart`, « Pointer avec la banque » et le callback `onOpenGap` de la feuille de compte, les clés l10n `gap*` et `accountPointWithBank` en fr et en. Seule `gapAdjustLabel` reste, utilisée par la carte Écart de solde de N06. `DemoBankSource` était déjà réduit en N06. `docs/product/BRAINSTORM.md` décrit maintenant la carte Écart de solde.
- **Tests** : ceux de l'écran, du pointage et leurs helpers sont supprimés, ainsi que les E2E `gap_review` et `gap_associate_any`. `adjustment_test.dart` aussi, couvert par `bank_status_test.dart`. `balance_adjustment_test.dart` est réécrit contre `balanceGapCardsProvider`. Ajouts : `account_sheet_bank_test.dart` (la feuille du Courant lié ne propose plus « Pointer avec la banque ») et l'E2E `associations_gap_card_test.dart` (Associations › drawer › Lier : la carte passe de 3/2/5 à 2/2/4).
- **Après la review** : l'orchestrateur a retiré un commentaire de doc orphelin de `account_sheet.dart`, remis `"@@locale"` dans les deux ARB (supprimé par erreur) et la ligne vide manquante de `accounts_screen.dart`.
- **Vérifié** :
  - `just test-summary` : +1489, tout passe (baseline +1577 ; l'écart correspond aux tests retirés).
  - `just lint` : propre.
  - `just e2e-summary` : +60, tout passe (63 − 4 retirés + 1 ajouté).
  - Le grep du critère ne renvoie rien dans `lib`, `test`, `integration_test` ni `docs`.
