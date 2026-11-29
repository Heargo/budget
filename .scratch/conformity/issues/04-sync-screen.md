# Conformité : écran Régularisation

Status: claimed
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

- [ ] Le titre « Régularisation » tient sur une ligne à 390 dp ; bouton retour et pastille d'état au-dessus.
- [ ] En-tête « Open banking · N comptes » avec l'état réel de la dernière synchro ; tuiles alignées à gauche ; bouton « Synchroniser maintenant » sur `a2` avec icône.
- [ ] Avec des éléments à traiter (source simulée des tests Z03), chaque type de carte a sa pastille, ses lignes BANQUE / SAISIE et ses boutons comme la maquette.
- [ ] Les tests Z03 / B05 passent (textes et clés gardés) ; E2E : la suite passe.

## Baseline

`flutter test` : ~1176 tests verts (après C03).

## Seams

- **Écran Régularisation en test widget** (`pumpApp`, `DemoData`, source bancaire simulée des tests Z03 / B05 pour les éléments à traiter et l'état de synchro, vue 390 dp) par les textes, les clés existantes (`sync.settings`…) et de nouvelles clés (`sync.back`, `sync.status`, `sync.header`, `sync.item.<kind>`) : attrape titre sur une ligne, bouton retour qui ramène à l'accueil, pastille d'état, en-tête « Open banking · N comptes » avec l'état réel, tuiles alignées à gauche, bouton « Synchroniser maintenant » sur `a2` avec icône, ligne d'accès valide, cartes à traiter (pastille de type, lignes BANQUE / SAISIE, boutons), règles apprises ; rate le rendu exact.
- **E2E `integration_test/launch_sync_test.dart`** ou le test de régularisation existant (garder vert) : ouvrir Régularisation et voir le titre et l'en-tête.

## Red

## Green

## Review

## Answer
