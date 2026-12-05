# Synchro : carte Écart de solde avec compteurs et ajustement, fin des cartes de Régularisation

Status: resolved
Type: task
Blocked by: N02, N05
UI: oui

Spec : `../spec.md` (Écart de solde ; Ce qui disparaît). Maquette : `?screen=sync`, puis Corriger l'écart › Créer l'ajustement. Associer d'abord SNCF et Le Petit Bistrot dans Associations : l'écart passe de 84,60 € à 8,60 €. **Suivre la maquette.**

## À faire

- Synchro, de haut en bas :
  - carte Open banking, avec la tuile du milieu renommée « Non saisies » (nombre de transactions bancaires non saisies, tous comptes) ;
  - carte Associations (N03) ;
  - une carte Écart de solde par `BalanceGapItem` ouvert ;
  - Règles apprises.
- Carte Écart de solde :
  - pastille « Écart de solde », « <date> · <compte> » ;
  - trois tuiles **En attente** (horloge), **Introuvables** (chaîne brisée rouge), **Non saisies** (cercle-plus orange), avec leur nombre et `Semantics` explicatif ;
  - lignes BANQUE « Solde banque » (dernière synchro) et SAISIE « Solde app » (en direct) ;
  - « L'app affiche X de plus|de moins que la banque. Associez les transactions pour l'expliquer, ou corrigez l'écart. » ;
  - bouton **Corriger l'écart**.

  Tuiles, solde app et texte se recalculent à chaque lien, ajout, correction ou ajustement.
- **Corriger l'écart** ouvre la boîte de dialogue :
  - pastille « Ajustement de solde », titre « Corriger l'écart ? » ;
  - ligne de l'opération à créer (icône de catégorie, « Ajustement de solde », « Divers|Autre revenu · <compte> · aujourd'hui », montant) ;
  - « Cette opération sera créée pour aligner le <compte> sur la banque (<solde banque>). Il reste N non saisies, N introuvables, N en attente : associez-les d'abord si elles expliquent l'écart. » (la phrase « Il reste… » seulement s'il en reste) ;
  - boutons Annuler et **Créer l'ajustement**.
- Créer l'ajustement :
  - opération `adjustment` du montant qui aligne exactement l'app sur la banque ;
  - toast « Ajustement de <montant> ajouté dans <catégorie> » avec Annuler ;
  - la carte affiche l'état fait « Écart corrigé · ajustement de <montant> ».
- Écart nul : texte « Les soldes de l'app et de la banque sont identiques. » et pas de bouton.
- Pastille d'en-tête de Synchro et badge de l'onglet : non saisies + cartes d'écart non nul (« N à vérifier »).
- La synchro garde le rapprochement automatique (`reconcile`, −2/+5 jours, libellé, règles) et la création des `BalanceGapItem`. Elle ne produit plus les autres items.

## Code à supprimer dans ce ticket

- `NewTransactionItem`, `AmountMismatchItem`, `LabelToLinkItem`, `InternalTransferItem`, `MissingEntryItem` :
  - leurs cartes dans `sync_screen.dart` ;
  - leurs branches de `resolveItemProvider` et les valeurs de `ReconciliationDecision` correspondantes ;
  - leur production dans `reconcile` (qui ne rend plus que les rapprochements automatiques) ;
  - leur persistance (colonnes `bankId2`, `manualId`… de `ReconciliationItems` si elles ne servent plus, migration).
- « Payé en espèces » : `paidInCashEntryIds`, son stockage (migration qui supprime les marques) et son filtre dans la synchro.
- `addRule` et le cas « Lier + créer une règle », si plus rien ne crée de règle (les règles existantes restent lues).
- L'accusé de réception seul (« Compris ») de la carte d'écart.
- Clés l10n fr et en de tout ce qui précède. Tests et E2E de ces cartes, réécrits ou supprimés.

Une recherche des symboles retirés ne renvoie rien dans `lib/`, `test/` ni `integration_test/`.

## Critères d'acceptation

- [x] Démo : tuiles 3 / 2 / 5, solde app 2 148,62 €, banque 2 064,02 €, « L'app affiche 84,60 € de plus que la banque ».
- [x] Ajouter SNCF puis lier Le Petit Bistrot avec correction ⇒ tuiles 2 / 2 / 3 et écart 8,60 €, sans synchro.
- [x] Corriger l'écart ⇒ boîte de dialogue avec « Ajustement de solde · Divers · Courant · aujourd'hui · −84,60 € » ; Annuler ne crée rien ; Créer ⇒ soldes égaux, carte « Écart corrigé · ajustement de −84,60 € », opération visible dans Opérations avec « Ajustement ».
- [x] Plus aucune carte Nouvelle transaction, Écart de montant, Libellé à lier, Virement interne, Saisie non trouvée, même après une synchro qui en aurait produit.
- [x] E2E : Synchro › Corriger l'écart › Créer l'ajustement ⇒ « Les soldes de l'app et de la banque sont identiques. »

## Baseline

`just test-summary` (2026-12-05) : `+1589: All tests passed!`

## Seams

1. **Cas d'usage / providers de `lib/application/`** dans un `ProviderContainer` (Drift en mémoire, `Clock` fixe) : la synchro (`reconcile` ne rend plus que les rapprochements automatiques et le `BalanceGapItem`), le provider de la carte Écart de solde (compteurs En attente / Introuvables / Non saisies, solde app en direct, solde banque, écart, état fait) recalculé après lien, ajout ou ajustement, et la création de l'ajustement (source `adjustment`, Divers / Autre revenu, montant exact). Attrape les règles et les chiffres ; rate la mise en page.
2. **Écran Synchro** en test widget (`pumpApp`, `DemoData`) : ordre des cartes, tuile « Non saisies » de la carte Open banking, carte Écart de solde (tuiles 3 / 2 / 5, soldes, texte, écart nul sans bouton), boîte de dialogue Corriger l'écart (ligne, phrase « Il reste… », Annuler ne crée rien), toast avec Annuler, état fait, pastille « N à vérifier », plus aucune carte de Régularisation. Attrape ce que voit l'utilisateur ; rate le parcours complet de l'app.
3. **E2E** `integration_test/` : Synchro › Corriger l'écart › Créer l'ajustement ⇒ « Les soldes de l'app et de la banque sont identiques. ». Attrape le parcours réel ; rate les cas limites.

## Comments

2026-12-05 : étape red interrompue à la demande de l'utilisateur, avant son rapport. Les tests en cours d'écriture sont dans l'arbre de travail, non commités et non vérifiés (pas de section `## Red` encore). À la reprise : relire le diff des tests, puis relancer `tdd-red` pour finir et écrire `## Red`.

## Red

- Fichiers de test : `test/application/balance_gap_card_test.dart` (nouveau ; importe `lib/application/balance_gap.dart` : `balanceGapCardsProvider` (StreamProvider de `BalanceGapCard{accountId, bankBalance, appBalance, gap = app − banque, pending, absent, unentered, adjustment?}`) et `adjustBalanceGapProvider` (`Future<Undo> Function(accountId)`)), `test/ui/screens/sync/sync_screen_test.dart` (réécrit ; clés `sync.gap.<acc>`, `.open`, `.pending`, `.absent`, `.unentered`), `test/ui/screens/sync/sync_conformity_test.dart` (réécrit), `test/data/paid_in_cash_migration_test.dart` (nouveau), `integration_test/sync_gap_card_test.dart` (nouveau) ; réécrits ou réduits : `test/application/{sync,real_sync,restore_backup,import_spreadsheet,balance_adjustment,gap_review,bank_links}_test.dart`, `test/domain/reconciliation/reconciliation_test.dart` (suppose `reconcile(...)` rend encore un `ReconciliationResult` avec `.autoMatches`), `test/ui/screens/gap/{gap_navigation,gap_adjustment}_test.dart`, `integration_test/{sync_screen,gap_review,gap_associate_any}_test.dart`, helpers `test/helpers/learned_rules.dart` (nouveau, `insertRule` : règles insérées en base car `addRule` disparaît), `gap_screen_setup.dart`, `sync_setup.dart`.
- Lancer : `flutter test test/application/balance_gap_card_test.dart test/application/sync_test.dart test/application/real_sync_test.dart test/ui/screens/sync/sync_screen_test.dart test/ui/screens/sync/sync_conformity_test.dart test/data/paid_in_cash_migration_test.dart` ; E2E : `just e2e-file sync_gap_card`
- En échec :
  - balance_gap_card_test (7 tests, fichier non compilable) — `balance_gap.dart`, `BalanceGapCard`, `balanceGapCardsProvider`, `adjustBalanceGapProvider` n'existent pas.
  - sync_screen_test (17 tests) — pas de carte `sync.gap.acc-current` (ordre des cartes, tuiles 3/2/5, soldes, textes, dialogue, toast, état fait, écart nul, anglais, pastille « 7 à vérifier »), tuile « Non saisies » absente, anciennes cartes (Nouvelle transaction…) toujours là.
  - sync_conformity_test (2) — tuile « Non saisies » absente ; pastille « 7 à vérifier » absente.
  - sync_test (5 : auto-match Boulangerie, saisie ancienne, 4 jours, deuxième synchro, fenêtre de fetch) et real_sync_test (1) — la synchro ouvre encore des items autres que `BalanceGapItem`.
  - paid_in_cash_migration_test (1) — la marque `paidInCash` survit à la migration depuis v11.
  - integration_test/sync_gap_card_test (1) — pas de carte d'écart ni de dialogue Corriger l'écart.
- Le reste (gap_*, restore_backup, bank_links, import_spreadsheet, balance_adjustment, reconciliation, E2E gap_*, sync_screen) passe encore.
- `just lint` ne signale que les symboles manquants de balance_gap_card_test.

## Green

- Fichiers : `lib/application/balance_gap.dart` (nouveau), `lib/ui/screens/sync/balance_gap_card.dart` (nouveau), `lib/ui/screens/sync/sync_screen.dart`, `lib/ui/shell.dart`, `lib/application/{sync,gap_review,backup}.dart`, `lib/domain/reconciliation/reconciliation.dart`, `lib/domain/{bank_sync_repository,backup/backup_codec}.dart`, `lib/data/db/database.dart` (+ `.g.dart`, schéma v12, `drift_schemas/drift_schema_v12.json`), `lib/data/repositories/drift_bank_sync_repository.dart`, `lib/ui/screens/associations/associate_drawer.dart`, ARB fr/en. Fichiers générés de test indexés : `test/data/generated_migrations/schema.dart`, `schema_v12.dart`.
- Changement : carte Écart de solde (tuiles, soldes, texte, dialogue, ajustement, état fait) lue du provider `balanceGapCardsProvider`, `adjustBalanceGapProvider` crée l'opération `adjustment` ; pastille et badge = non saisies + cartes d'écart non nul. Suppression des 5 types d'items, de leurs cartes, de `resolveItemProvider`, `ReconciliationDecision`, `ResolvedItem`, `addRule`, `paidInCashEntryIds`, « Compris » et des clés l10n ; migration v12 (supprime les lignes autres que `gap` et les colonnes `bank_id2`, `manual_id`, `suggested_category_id`). `reconcile` ne rend plus que les rapprochements automatiques. `syncKindMismatch` renommée `drawerMismatchBadge` (encore utilisée par le drawer).
- Suite : 1565 réussis / 12 échoués (baseline 1589 réussis, 0 échoué). Lint propre ; E2E `sync_gap_card`, `sync_screen`, `gap_review`, `gap_associate_any` passent. Les 12 échecs viennent de défauts des tests rouges (voir ci-dessous), pas du code.
- Questions ouvertes :
  - Les montants à millier des tests rouges (`sync_screen_test` : « 2 064,02 € », « 2 148,62 € », « 2 072,62 € ») utilisent U+00A0 comme séparateur de milliers ; `Money.format` produit U+202F (comme tous les autres tests). Avec U+202F ces tests passent (vérifié sur une copie).
  - Introuvables = 7 et non 2 sur la démo : `bankCounts` (N01, qui donne 0 sur la maquette) compte Monoprix et les 6 opérations `bank` sans référence de la démo. Aucune règle sans entorse ne donne 2 (Salle de sport est avant la couverture). `balance_gap_card_test` et `sync_screen_test` attendent 2 ; avec 7 (copie corrigée) tout passe. À trancher : règle ou critère.
  - `sync_conformity_test` « figure tiles » : `find.text('Non saisies')` trouve 2 widgets (tuile Open banking et tuile de la carte d'écart) ; impossible avec `sync_screen_test` qui exige le même texte dans la carte.
  - `test/ui/screens/no_dark_cards_test.dart` (non réécrit par le red) cherche encore « À vérifier » dans l'en-tête Synchro.
  - Le grep de `Compris` renvoie encore une assertion négative dans `sync_screen_test.dart` (test rouge).

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - test/ui/screens/sync/sync_screen_test.dart:190 — la chaîne « Compris » subsiste dans une assertion négative, alors que le ticket veut une recherche vide ; garder si voulu, sinon retirer.
  - lib/application/balance_gap.dart:14 — `defaultAdjustmentLabel` en français codé en dur dans la couche application (l'UI passe `gapAdjustLabel`) ; supprimer la valeur par défaut ou la rendre obligatoire.
  - lib/application/balance_gap.dart:54 — l'état « Écart corrigé » vit en mémoire de session (`_adjustmentsProvider`) et disparaît au redémarrage ; acceptable vu le ticket, à garder en tête.

## Answer

- **Construit** : `lib/application/balance_gap.dart` (`balanceGapCardsProvider` : compteurs En attente / Introuvables / Non saisies, solde app en direct, solde banque de la dernière synchro, écart et état fait ; `adjustBalanceGapProvider` : ajustement `adjustment` qui aligne exactement l'app sur la banque, avec Annuler). `lib/ui/screens/sync/balance_gap_card.dart` contient la carte et la boîte de dialogue Corriger l'écart. Synchro : tuile « Non saisies », ordre des cartes, pastille et badge « N à vérifier » (non saisies + écarts non nuls).
- **Supprimé** : les cinq types d'items de Régularisation, leurs cartes, `resolveItemProvider`, `ReconciliationDecision`, `ResolvedItem`, `addRule`, `paidInCashEntryIds`, « Compris » et leurs clés l10n fr et en. `reconcile` ne rend plus que les rapprochements automatiques. La migration v12 supprime les items autres que `gap` (marques « Payé en espèces » comprises) et les colonnes `bank_id2`, `manual_id` et `suggested_category_id`. `syncKindMismatch` est renommée `drawerMismatchBadge`, toujours utilisée par le drawer.
- **Décision de l'utilisateur** : Introuvables valait 7 sur la démo (6 opérations `bank` sans référence). Plutôt que de changer le critère, DemoData a été corrigée : les 8 opérations `bank` portent les références k15 à k22 (6 sur le Courant, 2 sur le Joint), et k15 (Auchan, 30 oct.) fait démarrer l'historique bancaire avant Salle de sport. On retrouve 3 / 2 / 5. Les tests Associations et l'historique de la démo sont réalignés (22 transactions, 16 liées, 6 non saisies), et la fixture `test/fixtures/backup/v1.json` est régénérée : la restauration ne dépend que de l'aller-retour.
- **Vérifié** : `just test-summary` +1577, tout passe (baseline +1589 ; l'écart vient des tests supprimés avec les anciennes cartes). `just lint` est propre. `just e2e-summary` passe en entier (63), dont `sync_gap_card`. Le grep des symboles retirés ne renvoie que la chaîne `paidInCash` du test de migration, qui vérifie la suppression, et « Compris » dans une assertion négative. Pas de capture : `takeScreenshot` échoue sur la cible Linux desktop.
