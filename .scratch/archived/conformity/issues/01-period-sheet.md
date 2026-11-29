# Conformité : feuille Période affichée

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md`. Maquette : bloc `FEUILLE : PÉRIODE` (accueil, toucher le bouton de période). Code : `lib/ui/widgets/period_sheet.dart`.

## Écarts constatés

- Pas de titre : la maquette affiche « Période affichée » (18, poids 600) sous la poignée.
- Fond de la feuille teinté (teinte de surface Material) : la maquette est blanche (`#FFFFFF`), rayon 32 en haut, poignée 40×4 `#CFCFD5`.
- Sélecteur Jour / Semaine / Mois / Année : conforme dans l'esprit ; vérifier piste `p.bg`, hauteur 40, pastille `ink`.
- Liste des périodes : la maquette les met dans un bloc `p.bg` arrondi 20, lignes de 50 séparées par un filet, avec pour chaque ligne le libellé (13, 600), une ligne secondaire (« Mois en cours · prévision » pour la période courante, « Réel » sinon ; 10, `#66666E`), le **montant dépensé** de la période à droite (12, 600, chiffres tabulaires) et un **bouton radio** (cercle 22 : plein `ink` si sélectionné, contour `#D5D5DB` sinon). L'app n'a qu'un libellé et une coche, sans montant. La liste défile (hauteur max 300).
- L'app ne montre qu'une période (le mois en cours) en Mois avec `DemoData` : la liste doit proposer les périodes passées avec des dépenses (au moins les 6 derniers mois, comme la maquette), du plus récent au plus ancien.
- « Revenir à aujourd'hui » : bouton contour pleine largeur (hauteur 48, rayon 24, bord `#D5D5DB`, texte 600) au lieu d'un bouton texte.
- Note sous le bouton : « Budget de la période au prorata du budget mensuel. La prévision n'existe que pour le mois en cours. » (11, `#55555D`).
- Bouton de période de l'accueil : son libellé est tronqué (« Nove... ») alors que la maquette affiche « Novembre 2026 » en entier ; il doit prendre la largeur dont il a besoin (le reste de la ligne a la place).

## Critères d'acceptation

- [x] La feuille a le titre « Période affichée », un fond blanc, sans teinte Material.
- [x] En Mois (`DemoData`, 27 nov. 2026) : « Novembre 2026 » (« Mois en cours · prévision ») puis les mois passés (« Réel »), chacun avec son montant dépensé (Novembre : `2 042,57 €` arrondi comme la maquette, `2 043 €`) et un radio ; celui de la période affichée est sélectionné.
- [x] Jour, Semaine, Année : mêmes lignes (libellé, ligne secondaire, montant, radio).
- [x] « Revenir à aujourd'hui » est un bouton contour pleine largeur ; la note est affichée.
- [x] Le bouton de période de l'accueil affiche « Novembre 2026 » sans troncature à 390 dp.
- [x] Les tests existants de la période (G07) passent ; E2E : la suite passe.

## Baseline

`flutter test` : 1144 tests, All tests passed! (après K01)

## Seams

- **Accueil et feuille Période en test widget** (`pumpApp`, `DemoData`, `Clock` fixe au 2026-11-27) par le bouton de période, les textes (« Période affichée », libellés, « Mois en cours · prévision », « Réel », montants, « Revenir à aujourd'hui », note) et la sémantique des radios : attrape titre, lignes avec montant et radio sélectionné, liste des mois passés, bouton contour, note, libellé non tronqué à 390 dp, fond blanc (couleur lue sur le widget de la feuille) ; rate le rendu exact (vérifié par capture).
- **E2E `integration_test/period_test.dart`** (existant, complété) : ouvrir la feuille, voir le titre et les montants, choisir Octobre 2026.

## Red

- Fichiers de test : `test/ui/widgets/period_sheet_test.dart` (nouveau, 11 tests), `integration_test/period_test.dart` (test ajouté)
- Lancer : `flutter test test/ui/widgets/period_sheet_test.dart` ; `just e2e-file period`
- En échec : 11 tests widget + 1 E2E (l'E2E existant passe toujours)
  - titre « Période affichée » — texte absent
  - fond blanc sans teinte, rayon 32 — la feuille a la couleur de surface teintée
  - Mois : novembre courant — pas de « Mois en cours · prévision », ni montant `2 043 €`, ni radio
  - Mois : 6 derniers mois — seul novembre est proposé (pas de `period.item.2026-10-01`)
  - Mois avec historique : montants 960 €…1 280 € — pas de montant dans les lignes
  - Jour — pas de montant ni de radio (`4 €`, `23 €`)
  - Semaine — pas de montant ni de radio (`28 €`)
  - Année — pas de montant ni de radio (`12 803 €`, `13 160 €`)
  - « Revenir à aujourd'hui » — pas un `OutlinedButton` pleine largeur
  - note sous le bouton — texte absent
  - bouton de période à 390 dp — libellé tronqué (`didExceedMaxLines`)
  - E2E : feuille Période, titre, montants, choix d'octobre — titre « Période affichée » absent

## Green

- Fichiers : lib/ui/widgets/period_sheet.dart, lib/ui/screens/dashboard/home_screen.dart, lib/application/dashboard/shown_period.dart, lib/domain/stats/spending.dart, lib/ui/theme/palettes.dart, lib/l10n/app_{fr,en}.arb (+ l10n générés)
- Changement : feuille blanche (rayon 32, poignée, titre, bloc `bg` de lignes libellé/sous-ligne/montant arrondi/radio, bouton contour, note) ; `selectablePeriodEntriesProvider` + `spentInPeriod` (montant par période, filtre de compte) ; mois : 6 derniers mois toujours proposés ; bouton de période de l'accueil à 13/500 (maquette) et sans `Spacer`.
- Suite : period_sheet + dashboard + theme : 56 réussis, 0 échoué ; lint propre (tests de montants corrigés par le coordinateur). Review C01 : jetons `handle` et `textMuted` dans la palette, radio sélectionné plein sans coche.
- Questions ouvertes : aucune

## Review

- Verdict : fix first
- Must fix : lib/ui/widgets/period_sheet.dart:67 et :149 — couleurs en dur `0xFFCFCFD5` (poignée) et `0xFF55555D` (note), contraire à la règle « couleurs via la palette » — ajouter des jetons dans `lib/ui/theme/palettes.dart` (ex. `handle`, `textMuted`) et les lire via `context.palette`.
- Consider : period_sheet.dart `_PeriodRow` — la coche à l'intérieur du radio plein n'est pas dans la maquette (cercle plein `ink`) — la retirer ou la confirmer ; shown_period.dart `selectablePeriodEntriesProvider` relit toutes les transactions à chaque changement d'unité — acceptable, à surveiller si volumineux.
- Re-review : corrections (jetons `handle` / `textMuted`, radio sans coche) vérifiées par l'orchestrateur sur le diff et les tests.

## Answer

- Feuille Période refaite d'après la maquette : fond blanc sans teinte, rayon 32, poignée, titre « Période affichée », sélecteur d'unité, lignes dans un bloc `bg` (libellé, « Mois en cours · prévision » ou « Réel », montant dépensé arrondi à l'euro, radio plein `ink` si sélectionné), bouton contour « Revenir à aujourd'hui », note.
- Montant par période : `spentInPeriod` (domaine, pur) et `selectablePeriodEntriesProvider` (filtre de compte de l'accueil). En Mois, les 6 derniers mois sont toujours proposés.
- Bouton de période de l'accueil en 13/500, plus de troncature à 390 dp.
- Nouveaux jetons de palette `handle` et `textMuted`.
- Tests : montants attendus corrigés par l'orchestrateur (espaces U+202F / U+00A0).
- Vérifié : suite complète (green) 1150 + 5 échecs dus aux espaces, puis `period_sheet_test` 11/11, dashboard + theme verts ; `just lint` propre ; `just e2e-file period` passe.
