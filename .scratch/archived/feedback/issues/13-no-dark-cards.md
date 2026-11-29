# Plus de carte noire : Comptes, Synchro, Budget

Status: resolved
Type: task
Blocked by: U10, U11, U12
UI: oui

Spec: `../spec.md` (Plus de carte noire)

## À faire

- Passer en carte blanche, conformes à la maquette :
  - `accounts_screen.dart` : carte « Total sur N comptes » (`?screen=accts`) : total `ink`, pastille synchro inchangée, bouton Budget en contour `#D5D5DB`, texte `ink` ;
  - `sync_screen.dart` : en-tête « Open banking · N comptes » (`?screen=sync`) : tuiles de chiffres sur `bg`, libellés `#66666E` ;
  - `budget_screen.dart` : récapitulatif « Budget des comptes » (`?screen=budget`) : piste de la jauge `#EFEFF2`.
- Si un résumé noir existe sur l'écran des paiements programmés ou la carte Connexion bancaire des réglages, même traitement.
- Supprimer `lib/ui/widgets/dark_card.dart` s'il n'a plus d'usage (U10 à U12 retirent ceux des statistiques et du solde prévu).
- Vérifier visuellement contre la maquette, palettes Pastel et Océan.

## Critères d'acceptation

- [x] Comptes, Synchro et Budget n'ont plus de carte à fond `ink` ; textes et chiffres restent lisibles (contraste ≥ 4,5:1 pour les libellés secondaires).
- [x] `grep -rn DarkCard lib/` ne trouve rien.
- [x] Les tests existants de ces écrans passent (textes et clés inchangés).
- [x] E2E : la suite passe.

## Baseline

`just test-summary` : 878 tests, All tests passed! (après U12)

## Seams

- **Écrans Comptes, Synchro et Budget en test widget** (`pumpApp`, `DemoData`) par leurs textes et clés existants : aucun `DarkCard` dans ces écrans (puis dans `lib/`), textes et clés inchangés, contraste ≥ 4,5:1 des libellés secondaires sur blanc (couleur lue sur le widget `Text`). Rate le rendu (espacements, couleurs exactes) : vérifié par capture contre la maquette.
- **E2E** : la suite existante (aucun nouveau parcours).

## Red

- Fichiers de test : `test/ui/screens/no_dark_cards_test.dart` (nouveau), `test/helpers/black_card.dart` (finder `blackCards()` : Container `ink` rayon 28, sans dépendre de `DarkCard`) ; `balance_legend_test.dart` et `stats/{trend,season,categories,evolution}_legend_test.dart` migrés de `find.byType(DarkCard)` vers `blackCards()` (ils passent toujours).
- Lancer : `timeout 120 flutter test test/ui/screens/no_dark_cards_test.dart`
- En échec : 4 tests
  - Accounts : carte du total blanche, libellé lisible — une carte noire existe encore (et libellé blanc sur blanc)
  - Sync : en-tête blanc, libellés lisibles — carte noire présente
  - Budget : récapitulatif blanc, libellés lisibles — carte noire présente
  - `DarkCard` n'existe plus dans lib/ — `dark_card.dart` existe encore et 3 écrans l'utilisent

## Green

- Fichiers : `lib/ui/screens/accounts/accounts_screen.dart`, `lib/ui/screens/budget/budget_screen.dart`, `lib/ui/screens/sync/sync_screen.dart`, `lib/ui/theme/palettes.dart` (getters `line` #EFEFF2 et `outline` #D5D5DB), `lib/ui/widgets/dark_card.dart` supprimé
- Changement : total Comptes, en-tête Synchro et récap Budget en carte blanche (`p.card`, texte `ink`, libellés `p.textSecondary` #66666E) ; bouton Budget en contour `p.outline` ; tuiles de chiffres Synchro sur `p.bg` ; piste de jauge `p.line` ; bouton « Synchroniser » passé en fond `ink` (sinon blanc sur blanc).
- Suite : 3 des 4 tests rouges passent (Sync, Budget, DarkCard supprimé). Test Accounts toujours rouge : voir question. Suite complète : 881 réussis, 1 échec (celui-ci) ; 2 échecs d'import vus sur un run complet sont des flakys (passent isolément, avec et sans mon changement). Lint propre, aucun fichier de test modifié par moi.
- Questions ouvertes : `no_dark_cards_test.dart` ligne 43 cherche `'11 532,72 €'` avec espaces ordinaires, alors que l'écran rend `'11 532,72 €'` (cf. `accounts_screen_test.dart` ligne 8, qui passe). Le test ne peut pas passer sans casser ce dernier : à corriger côté red (utiliser les espaces U+202F / U+00A0).

## Review

- Verdict : ship.
- Corrections de l'orchestrateur :
  - dans `no_dark_cards_test.dart`, le montant attendu est écrit avec U+202F / U+00A0 ;
  - la migration de red (5 tests de `DarkCard` vers `blackCards()`) a été réindexée après un `stash` de green.
- Consider laissés : le helper de contraste suppose un fond blanc ; le motif « Container blanc rayon 28 » est dupliqué dans Comptes et Budget alors que `PastelCard(color: p.card)` le couvre.

## Answer

- Total de Comptes, en-tête de Synchro et récapitulatif de Budget passent en carte blanche : texte `ink`, libellés `textSecondary`, bouton Budget en contour (`p.outline`), tuiles de chiffres sur `bg`, piste de jauge `p.line`, bouton « Synchroniser » en fond `ink`.
- `DarkCard` est supprimé de `lib/`. Les tests vérifient l'absence de carte noire par `blackCards()` (`test/helpers/black_card.dart`).
- Les paiements programmés et la carte Connexion bancaire n'avaient pas de fond noir dans l'app : rien à changer.
- Vérifié :
  - `just test-summary` : 882 réussis (baseline 878) ;
  - lint propre ;
  - `just e2e-summary` : 40 réussis ;
  - captures Pastel (Comptes, Synchro, Budget) et Océan (Comptes, Synchro) comparées à la maquette.
