# Retrait de l'écran Correction d'écart

Status: ready-for-agent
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

- [ ] `grep -rn "GapScreen\|gapReview\|GapReview\|pointAccount\|GapLine\|accountPointWithBank" lib test integration_test` ne renvoie rien.
- [ ] La feuille d'un compte lié ne propose plus « Pointer avec la banque ».
- [ ] `just lint` propre, sans import ni symbole inutilisé. `flutter test` et la suite E2E aussi verts que la baseline, hors tests retirés.
- [ ] Le parcours complet (Associations, drawer, Écart de solde) reste vert en E2E.
