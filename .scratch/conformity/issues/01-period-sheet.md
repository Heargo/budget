# Conformité : feuille Période affichée

Status: claimed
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

- [ ] La feuille a le titre « Période affichée », un fond blanc, sans teinte Material.
- [ ] En Mois (`DemoData`, 27 nov. 2026) : « Novembre 2026 » (« Mois en cours · prévision ») puis les mois passés (« Réel »), chacun avec son montant dépensé (Novembre : `2 042,57 €` arrondi comme la maquette, `2 043 €`) et un radio ; celui de la période affichée est sélectionné.
- [ ] Jour, Semaine, Année : mêmes lignes (libellé, ligne secondaire, montant, radio).
- [ ] « Revenir à aujourd'hui » est un bouton contour pleine largeur ; la note est affichée.
- [ ] Le bouton de période de l'accueil affiche « Novembre 2026 » sans troncature à 390 dp.
- [ ] Les tests existants de la période (G07) passent ; E2E : la suite passe.

## Baseline

`flutter test` : 1144 tests, All tests passed! (après K01)

## Seams

- **Accueil et feuille Période en test widget** (`pumpApp`, `DemoData`, `Clock` fixe au 2026-11-27) par le bouton de période, les textes (« Période affichée », libellés, « Mois en cours · prévision », « Réel », montants, « Revenir à aujourd'hui », note) et la sémantique des radios : attrape titre, lignes avec montant et radio sélectionné, liste des mois passés, bouton contour, note, libellé non tronqué à 390 dp, fond blanc (couleur lue sur le widget de la feuille) ; rate le rendu exact (vérifié par capture).
- **E2E `integration_test/period_test.dart`** (existant, complété) : ouvrir la feuille, voir le titre et les montants, choisir Octobre 2026.

## Red

## Green

## Review

## Answer
