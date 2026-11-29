# Libellé personnalisé et suggestions de libellés

Status: claimed
Type: task
Blocked by: aucun
UI: oui

Spec : `../spec.md`

Maquette : `docs/product/maquette/index.html?screen=add` (champ « Libellé » et puces).

## À faire

- Domaine : `lib/domain/labels/label_suggestions.dart`, fonction pure `suggestLabels` (spec, « Calcul des suggestions ») : candidats, regroupement, poids (récence, montant, jour, mois), tri, filtre par texte sans casse ni accents, 4 au plus.
- Application : provider des suggestions sur le dépôt d'opérations existant (pas de nouvelle table) ; `addTransaction`, `addTransfer`, `scheduleEntry`, `scheduleRepeat`, `updateTransaction`, `updateScheduledPayment` reçoivent le libellé choisi (normalisé, vide ⇒ nom de la catégorie ou `transferLabel`).
- Écran Ajout : champ `Key('add.label')` sous les catégories, placeholder, bouton effacer, indication, puces de suggestions (`Key('add.labelSuggestion.<libellé>')`), toucher une puce remplit le champ.
- Modification d'une opération et d'un paiement programmé : préremplissage selon la spec ; champ vide ⇒ le libellé suit la catégorie (corrige le libellé figé sur l'ancienne catégorie) ; libellé modifiable sur une opération verrouillée par la banque.
- Libellés fr / en.

## Critères d'acceptation

- [ ] Saisir 12,50 € en Restaurants avec le libellé « Pizza Nonna » : l'opération enregistrée a ce libellé ; il s'affiche dans « Dernières opérations » et la recherche « pizza » de la liste des opérations la trouve.
- [ ] Champ vide : le libellé reste le nom de la catégorie (dépense, revenu) ou `transferLabel` (virement), comme avant. « ␠ Pizza␠␠Nonna ␠ » est enregistré « Pizza Nonna ». 61 caractères ne passent pas.
- [ ] Virement avec libellé « Épargne vacances » : les deux jambes portent ce libellé.
- [ ] Saisie future ou avec répétition et libellé « Netflix » : le paiement programmé et les opérations qu'il crée portent « Netflix ».
- [ ] Modifier une opération dont le libellé est le nom de sa catégorie (Courses) : champ vide ; passer en Restaurants et enregistrer ⇒ libellé « Restaurants ». Libellé personnalisé : champ prérempli, gardé si on change de catégorie.
- [ ] Opération `bank` verrouillée : le libellé se modifie et s'enregistre sans déverrouiller ; montant et date restent ceux de la banque.
- [ ] `suggestLabels` (historique synthétique, saisie un vendredi de novembre) : « Cantine » 20 fois à ~9 € du lundi au jeudi, « Pizza Nonna » 12 fois à ~18 € le vendredi :
  - 9 € ⇒ « Cantine » avant « Pizza Nonna » ; 18 € ⇒ « Pizza Nonna » avant « Cantine » ;
  - à montant et nombre égaux, le libellé du même jour de semaine passe devant ; de même pour le même mois de l'année ; à tout égal, le plus récent passe devant ;
  - exclus : autre catégorie, virements, source `bank`, libellé égal au nom de la catégorie (« restaurants »), plus de 730 jours, après la date de saisie, opération en cours de modification ;
  - « pizza nonna » et « Pizza  Nonna » comptent pour un seul libellé, affiché selon l'occurrence la plus récente ;
  - 4 résultats au plus ; texte « pi » ⇒ « Pizza Nonna » seulement ; « PIZZA » et « pïzza » trouvent « Pizza Nonna » ; texte sans correspondance ⇒ liste vide ; texte égal à une suggestion ⇒ pas de filtre.
- [ ] Écran Ajout (DemoData) : en Restaurants, les puces apparaissent ; toucher une puce remplit `add.label` et la marque sélectionnée ; changer le montant réordonne les puces ; Virement : pas de puces ; catégorie sans historique : pas de puces.
- [ ] Le focus automatique reste sur le montant à l'ouverture (U01).
- [ ] E2E : nouvelle dépense, toucher une suggestion, enregistrer, le libellé s'affiche à l'accueil.

## Baseline

`just test-summary` : 1089 tests, All tests passed!

## Seams

- **`suggestLabels` de `lib/domain/labels/`** (Dart pur, historique synthétique, date de saisie en paramètre) : attrape candidats, exclusions, regroupement, poids (récence, montant, jour, mois), tri, filtre par texte, limite 4 ; rate le branchement à l'écran.
- **Écran Ajout en test widget** (`pumpApp`, `DemoData`, base Drift en mémoire) par `Key('add.label')`, `Key('add.labelSuggestion.<libellé>')` et les textes, puis lecture des opérations / paiements programmés enregistrés dans le dépôt : attrape champ, placeholder, normalisation, longueur max, puces et remplissage, virement (deux jambes), saisie future / répétition, modification (préremplissage, libellé qui suit la catégorie, opération bancaire verrouillée), focus sur le montant ; rate l'app complète.
- **E2E `integration_test/`** : nouvelle dépense, toucher une suggestion, enregistrer, le libellé s'affiche à l'accueil.

## Red

## Green

## Review

## Answer
