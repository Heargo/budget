# Saisie des montants et composants partagés (dette de A01)

Status: ready-for-agent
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
