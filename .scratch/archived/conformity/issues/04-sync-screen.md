# Conformité : écran Régularisation

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md`. Maquette : bloc `SYNCHRO / RÉGULARISATION` (`?screen=sync`). Code : `lib/ui/screens/sync/sync_screen.dart`.

## Écarts constatés

- **Titre coupé** : « Régularisa / tion » sur deux lignes, parce que le titre partage la ligne avec la pastille d'état et le bouton réglages. Maquette : ligne du haut avec bouton retour rond 44 à gauche (retour à l'accueil, comme U05) et pastille d'état à droite (« 5 à vérifier » sur `a3`, « Tout est à jour » sur `a2`) ; le titre « Régularisation » en dessous, sur une ligne. Le bouton réglages (`sync.settings`) reste sur la ligne du haut, à droite de la pastille.
- Carte d'en-tête : la maquette a une ligne icône banque (cercle 40 sur `a2`) + « Open banking · N comptes » (14, 600) + « Dernière synchro aujourd'hui 06:02 » (11, `#66666E`) ; l'app a « Source : banque (Enable Banking) / Jamais synchronisé » en texte gris. Garder les vrais textes de l'état (jamais synchronisé, date de la dernière synchro) dans cette mise en forme.
- Tuiles de chiffres (Rapprochées auto, À vérifier, Règles) : chiffre aligné à gauche (20, 600) et libellé dessous aligné à gauche (10, `#66666E`), tuiles sur `p.bg` rayon 16 ; l'app centre les chiffres.
- Bouton « Synchroniser maintenant » : pilule pleine largeur sur `a2` avec icône synchro, texte `ink` (maquette) ; l'app : fond `ink` texte blanc.
- Sous le bouton : « Auto chaque jour à 06:00 et au lancement si > 24 h · accès valide jusqu'au 26 mai 2027 » (10, `#66666E`, centré) quand l'accès bancaire est configuré (date d'expiration réelle).
- Cartes à traiter : étiquette de type en pastille colorée (Nouvelle transaction `a3`, Écart de montant `a1`, Libellé à lier `a2`, Virement interne `a2`, Saisie non trouvée `a1`), date · compte à droite ; lignes « BANQUE » et « SAISIE » sur `p.bg` rayon 12 (libellé banque en police à chasse fixe) ; texte d'aide ; deux boutons pilule (principal `ink`, secondaire contour). Vérifier l'app contre ce modèle et aligner.
- « Règles apprises » : carte blanche, une ligne par règle : motif en chasse fixe, flèche, catégorie en pastille `a1`. « Aucune règle pour l'instant » reste quand il n'y en a pas.

## Critères d'acceptation

- [x] Le titre « Régularisation » tient sur une ligne à 390 dp ; bouton retour et pastille d'état au-dessus.
- [x] En-tête « Open banking · N comptes » avec l'état réel de la dernière synchro ; tuiles alignées à gauche ; bouton « Synchroniser maintenant » sur `a2` avec icône.
- [x] Avec des éléments à traiter (source simulée des tests Z03), chaque type de carte a sa pastille, ses lignes BANQUE / SAISIE et ses boutons comme la maquette.
- [x] Les tests Z03 / B05 passent (textes et clés gardés) ; E2E : la suite passe.

## Baseline

`flutter test` : ~1176 tests verts (après C03).

## Seams

- **Écran Régularisation en test widget** (`pumpApp`, `DemoData`, source bancaire simulée des tests Z03 / B05 pour les éléments à traiter et l'état de synchro, vue 390 dp) par les textes, les clés existantes (`sync.settings`…) et de nouvelles clés (`sync.back`, `sync.status`, `sync.header`, `sync.item.<kind>`) : attrape titre sur une ligne, bouton retour qui ramène à l'accueil, pastille d'état, en-tête « Open banking · N comptes » avec l'état réel, tuiles alignées à gauche, bouton « Synchroniser maintenant » sur `a2` avec icône, ligne d'accès valide, cartes à traiter (pastille de type, lignes BANQUE / SAISIE, boutons), règles apprises ; rate le rendu exact.
- **E2E `integration_test/launch_sync_test.dart`** ou le test de régularisation existant (garder vert) : ouvrir Régularisation et voir le titre et l'en-tête.

## Red

- Fichiers de test : `test/ui/screens/sync/sync_conformity_test.dart` (nouveau), `integration_test/sync_screen_test.dart` (un test ajouté)
- Lancer : `timeout 120 flutter test test/ui/screens/sync/sync_conformity_test.dart` ; `just e2e-file sync_screen`
- Clés attendues : `sync.back`, `sync.status`, `sync.header`, `sync.item.<new|mismatch|label|transfer|missing>` (sur la carte entière) ; icône banque `Icons.account_balance_rounded`, retour `Icons.arrow_back_rounded` (tooltip « Retour »), flèche de règle `Icons.arrow_forward_rounded`, bouton synchro `Icons.sync_rounded` ; lignes BANQUE/SAISIE sur `p.bg` rayon 12 ; boutons de carte hauteur 44, principal `ink`.
- En échec : 13 tests (12 widget + 1 E2E)
  - titre sur une ligne 390 dp — titre sur 308 dp de haut, pas de `sync.back` / `sync.status`
  - bouton retour — `sync.back` absent
  - pastille d'état — `sync.status` absent
  - en-tête Open banking — `sync.header` absent
  - jamais synchronisé — `sync.header` absent
  - tuiles à gauche — chiffres centrés, taille 22 au lieu de 20
  - bouton Synchroniser — fond `ink` au lieu de `a2`
  - ligne d'accès valide — texte absent
  - cartes à traiter — `sync.item.*` absentes
  - carte écart — `sync.item.mismatch` absente
  - virement interne — `sync.item.transfer` absente
  - règles apprises — pastille de catégorie blanche au lieu de `a1`
  - E2E — titre sur deux lignes (88 dp) à 390 dp

## Green

- Fichiers : `lib/ui/screens/sync/sync_screen.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : ligne du haut (retour `sync.back`, pastille `sync.status`, réglages), titre sur une ligne, carte `sync.header` (icône banque, « Open banking · N comptes », tuiles à gauche, bouton `a2` avec icône, ligne d'accès valide via `bankValidUntilProvider`), cartes `sync.item.<kind>` (pastilles, lignes BANQUE/SAISIE sur `p.bg`, chasse fixe, boutons 44 principal `ink` / contour), règles en pastille `a1` avec flèche. `syncSource` remplacée par `syncHeaderTitle` et `syncAutoLine`.
- Suite : 1185 réussis / 3 échoués sur la suite complète (2 du fichier rouge, voir ci-dessous ; 1 flaky `account_budget_test` qui passe seul) ; lint propre ; E2E `sync_screen` 2/2.
- Questions ouvertes : 2 tests de `sync_conformity_test.dart` ne peuvent pas passer : `find.byType(ButtonStyleButton)` (lignes 230-233 et 286-290) compare le `runtimeType` exact, or `ButtonStyleButton` est abstrait, donc 0 résultat quel que soit le bouton. À corriger côté test (`find.bySubtype<ButtonStyleButton>()`).

## Review

- Verdict : ship
- Must fix : aucun
- Consider : sync_screen.dart (`_ItemCard.action`) — cibles des boutons de carte à 44 dp (< 48 de rules.md), mais imposé par la maquette et le ticket ; à garder en tête si la règle prime. sync_screen.dart (`BalanceGapItem`) — clé `sync.item.gap` hors liste du ticket, sans test : inoffensif. sync_screen.dart — `fontFamily: 'monospace'` répété 3 fois (règles, lignes banque) : extraire une constante si un 4e usage apparaît.

## Answer

- Régularisation d'après la maquette : ligne du haut avec retour `sync.back` (vers l'accueil), pastille d'état `sync.status` et réglages ; titre « Régularisation » sur une ligne.
- En-tête `sync.header` : icône banque sur `a2`, « Open banking · N comptes », état de la dernière synchro ; tuiles alignées à gauche ; « Synchroniser maintenant » sur `a2` avec icône ; ligne « Auto chaque jour à 06:00… accès valide jusqu'au … » quand l'accès est configuré (`bankValidUntilProvider`).
- Cartes `sync.item.<kind>` : pastille de type, date · compte, lignes BANQUE / SAISIE sur `bg` (libellé banque en chasse fixe), boutons de 44 (principal `ink`, secondaire contour). Règles apprises : motif en chasse fixe, flèche, catégorie en pastille `a1`.
- Tests rouges : 2 finders corrigés par l'orchestrateur (`find.bySubtype<ButtonStyleButton>()`).
- Vérifié : suite complète (green) 1185 verts + l'instable connu `account_budget_test` ; `test/ui/screens/sync` 24 verts ; `just lint` propre ; `just e2e-file sync_screen` vert.
