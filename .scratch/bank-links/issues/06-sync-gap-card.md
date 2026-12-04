# Synchro : carte Écart de solde avec compteurs et ajustement, fin des cartes de Régularisation

Status: ready-for-agent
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

- [ ] Démo : tuiles 3 / 2 / 5, solde app 2 148,62 €, banque 2 064,02 €, « L'app affiche 84,60 € de plus que la banque ».
- [ ] Ajouter SNCF puis lier Le Petit Bistrot avec correction ⇒ tuiles 2 / 2 / 3 et écart 8,60 €, sans synchro.
- [ ] Corriger l'écart ⇒ boîte de dialogue avec « Ajustement de solde · Divers · Courant · aujourd'hui · −84,60 € » ; Annuler ne crée rien ; Créer ⇒ soldes égaux, carte « Écart corrigé · ajustement de −84,60 € », opération visible dans Opérations avec « Ajustement ».
- [ ] Plus aucune carte Nouvelle transaction, Écart de montant, Libellé à lier, Virement interne, Saisie non trouvée, même après une synchro qui en aurait produit.
- [ ] E2E : Synchro › Corriger l'écart › Créer l'ajustement ⇒ « Les soldes de l'app et de la banque sont identiques. »
