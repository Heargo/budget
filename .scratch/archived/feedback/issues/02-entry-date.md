# Choisir la date d'une saisie

Status: resolved
Type: task
Blocked by: U01
UI: oui

Spec: `../spec.md` (Date de saisie)

## À faire

- Écran Ajout : la mention « Aujourd'hui » sous le montant devient une pastille date (`Key('add.date')`) : « Aujourd'hui », « Hier », sinon la date courte localisée.
- Appui → `showDatePicker`, bornes 1er janv. 2000 → aujourd'hui (`Clock`), date initiale = date courante de la saisie.
- La date choisie est celle de l'opération créée (dépense, revenu, virement : les deux mouvements) ; avec une répétition, c'est la date de début de la récurrence (la feuille Répétition la reçoit au lieu de `_today`).
- Édition (S04) d'une saisie manuelle : date modifiable, enregistrée par `updateTransaction`. `bank` / `matched` : pastille inerte (mention « fixé par la banque » conservée).
- Cas d'usage `addTransaction` / `addTransfer` : prennent la date en paramètre si ce n'est pas déjà le cas ; testés dans un `ProviderContainer`.

## Critères d'acceptation

- [ ] Choisir « hier » puis enregistrer : l'opération est datée d'hier, et apparaît dans l'accueil du mois.
- [ ] Choisir le dernier jour du mois précédent : l'opération n'est pas dans le total du mois en cours.
- [ ] Un jour futur n'est pas sélectionnable.
- [ ] Répétition mensuelle à partir du 10 du mois : la première échéance est le 10.
- [ ] Modifier la date d'une saisie manuelle la met à jour en base ; impossible sur une opération rapprochée.
- [ ] E2E : saisir une dépense datée d'hier.

## Baseline

`just test-summary` : All tests passed (428).

## Seams

- **Cas d'usage de `lib/application/entry.dart`** (`addTransaction` / `addTransfer` / `updateTransaction`) dans un `ProviderContainer` (Drift en mémoire, `Clock` fixe) : la date passée est celle des opérations écrites (les deux jambes d'un virement) ; `updateTransaction` refuse un changement de date sur `bank` / `matched`. Attrape une date ignorée ; rate l'UI.
- **Écran Ajout en test widget** (`pumpApp`, `DemoData`) : la pastille `Key('add.date')` affiche « Aujourd'hui », ouvre le `DatePicker` ; choisir hier → « Hier », Enregistrer → l'opération est datée d'hier et apparaît à l'accueil ; le dernier jour du mois précédent ne compte pas dans le total du mois ; un jour futur n'est pas sélectionnable ; répétition mensuelle depuis le 10 → première échéance le 10 ; en édition manuelle la date se change, en opération rapprochée la pastille est inerte. Attrape le câblage ; rate le rendu natif du sélecteur.
- **E2E** `integration_test/add_expense_test.dart` : saisir une dépense datée d'hier. Attention : les montants affichés utilisent U+202F et U+00A0 (`intl`), pas des espaces ASCII.

## Red

- Fichiers de test : `test/application/entry_date_test.dart`, `test/ui/screens/add/entry_date_test.dart`, `integration_test/add_expense_test.dart` (3e test, non lancé)
- Lancer : `timeout 150 flutter test test/application/entry_date_test.dart test/ui/screens/add/entry_date_test.dart` ; E2E : `just e2e-file add_expense_test.dart`
- Signature attendue : `addTransaction` / `addTransfer` gardent `clock:` et reçoivent `date: DateTime` (nommé) ; `Key('add.date')`.
- En échec : 4 tests application (compilation : paramètre `date` inexistant), 10 tests widget (pastille `add.date` absente) :
  - addTransaction / addTransfer écrivent la date passée — paramètre `date` manquant
  - updateTransaction change la date manuelle / refuse sur matched — fichier ne compile pas (même fichier)
  - pastille « Aujourd'hui » / « Today », ouverture du DatePicker, hier, 31 du mois précédent, jour futur, virement, répétition le 10, édition manuelle, édition rapprochée inerte — `Key('add.date')` introuvable

## Green

- Fichiers : `lib/application/entry.dart`, `lib/ui/screens/add/add_screen.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ `app_localizations*.dart` régénérés)
- Changement : `addTransaction` / `addTransfer` reçoivent `DateTime? date` (défaut : aujourd'hui selon `clock`). L'écran Ajout remplace la mention `todayHint` par la pastille `Key('add.date')` (Aujourd'hui / Hier / date courte, `showDatePicker` borné 2000 → aujourd'hui). La date alimente la création, l'édition manuelle (inerte si bank/matched) et le début de la répétition. Clés ARB `dateToday` / `dateYesterday` ajoutées, `todayHint` supprimée.
- Suite : 441 réussis / 1 échoué (baseline 428 ; +14 tests rouges, 13 verts)
- Questions ouvertes : le test « a monthly repetition from the 10th » (test/ui/screens/add/entry_date_test.dart:213-218) échoue sur `_rows(..., 'Restaurants')` : il ne choisit aucune catégorie, or la catégorie par défaut de DemoData est « Courses » (la ligne écrite est bien `Courses -999 2026-11-10`, la récurrence démarre bien le 10). Le test doit taper « Restaurants » ou chercher le libellé « Courses ».

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/screens/add/add_screen.dart (`_TopContent`) : `today` (= `_date`, passé à la feuille Répétition) et `todayDate` (= vraie date du jour) cohabitent, noms trompeurs ; renommer `today` en `repeatStart` et `todayDate` en `today`.
  - lib/ui/screens/add/add_screen.dart:143 : `late DateTime _date` déclaré au milieu de la classe, loin des autres champs d'état ; le regrouper avec eux.
  - test/ui/screens/add/entry_date_test.dart : l'édition de la date d'un virement (propagation aux deux jambes par `updateTransaction`) et la date initiale du sélecteur (= date courante de la saisie) ne sont pas testées.
  - test « a future day is not selectable » : il vérifie seulement que la pastille reste « Aujourd'hui » ; acceptable, mais ne distingue pas un jour désactivé d'un OK ignoré.

## Answer

`addTransaction` / `addTransfer` prennent `DateTime? date` (défaut : aujourd'hui selon `clock`). Écran Ajout : la mention « Aujourd'hui » devient la pastille `Key('add.date')` (Aujourd'hui / Hier / date courte `yMMMd`), qui ouvre `showDatePicker` borné du 1er janv. 2000 à aujourd'hui ; la date sert à la création (les deux jambes d'un virement), à l'édition manuelle et au début de la répétition ; pastille inerte sur `bank` / `matched`. Clés ARB `dateToday` / `dateYesterday`, `todayHint` retirée. Un test rouge corrigé à l'orchestration (libellé « Courses », catégorie par défaut). Vérifié : 14 tests (4 application, 10 widget), `just test-summary` 442 verts, lint propre, `just e2e-summary` 24 verts (dont une dépense datée d'hier).
