# Statut bancaire d'une opération et liaison automatique (domaine)

Status: resolved
Type: task
Blocked by: aucun
UI: non

Spec : `../spec.md` (Statut bancaire d'une opération ; Liaison automatique).

## À faire

Fonctions pures dans `lib/domain/reconciliation/` (Dart pur, `today` en paramètre) :

- `BankStatus { linked, pending, absent }` et `bankStatus(Transaction entry, {required bool accountLinked, required DateTime? coverageStart, required DateTime today}) -> BankStatus?`. La fonction renvoie `null` (pas de statut) dans ces cas :
  - ajustement ;
  - opération future ;
  - compte non lié ;
  - opération antérieure à `coverageStart` (la plus ancienne transaction bancaire connue du compte, `null` si aucune) ;
  - opération importée non liée.

  Sinon : `linked` si l'opération a une `bankReference`. Sinon `pending` si elle est datée de `bankDateDaysAfter` (5) jours au plus, `absent` au-delà.
- `bestMatch(BankTransaction bank, Iterable<Transaction> entries) -> Transaction?` : même montant exact, au plus 3 jours d'écart (avant ou après), la plus proche en date, la plus récente à égalité. Aucune autre règle : pas de filtre de compte, de libellé ni de statut.
- `BankCounts {pending, absent, unentered}` et `bankCounts(...)` pour un compte : les opérations en attente et introuvables du compte, et ses transactions bancaires qu'aucune opération ne porte.
- GLOSSARY.md, section Banque :
  - remplacer les entrées Régularisation et Correction d'écart par **Associations** et **Statut bancaire** (liée, en attente, introuvable, non saisie) ;
  - mettre à jour l'entrée Rapprochement : « validée par la banque » devient « liée à la banque ».

## Critères d'acceptation

- [x] Opération non liée d'il y a 5 jours ⇒ `pending` ; de 6 jours ⇒ `absent` ; liée ⇒ `linked`.
- [x] Ajustement, opération future, compte non lié, opération antérieure à la couverture, importée non liée ⇒ `null`.
- [x] `bestMatch` : PRLV BASIC FIT −29,90 € du 2 nov. retient « Salle de sport » −29,90 € du 31 oct. (mois précédent) ; CB LECLERC DRIVE −61,30 € du 22 nov. ne retient pas « Courses drive » du 17 nov. (5 jours) ; à 1 et 2 jours, celle à 1 jour ; montant −45,00 contre −54,00 ⇒ aucune.
- [x] `bestMatch` retient une opération déjà liée ou d'un autre compte si c'est la plus proche.
- [x] Les compteurs du Compte courant de la maquette donnent 3 en attente, 0 introuvable, 5 non saisies (critère d'origine : 2 introuvables, corrigé, voir `## Comments`).

## Baseline

`just test-summary` : `01:56 +1473: All tests passed!` (2026-12-04, `cf319b0`).

## Seams

- **`bankStatus` et `bestMatch` de `lib/domain/reconciliation/`**, testés directement en Dart pur (`today` passé en paramètre) : attrape chaque règle de statut (seuil 5/6 jours, exclusions) et de liaison automatique (montant exact, ±3 jours, plus proche, plus récente à égalité, aucun filtre de compte ni de statut) ; rate l'affichage et la persistance des liens (N02, N05).
- **`bankCounts` sur le Compte courant de la maquette**, transcrit en fixture Dart pur (sans base, sans `DemoData`) : attrape la cohérence des compteurs avec les règles du ticket appliquées aux données de la maquette ; rate le câblage en provider et la carte Synchro (N06). Seam d'origine (`DemoData`) abandonné : les données de démo de l'app ne reproduisent pas la maquette.

## Red

- Fichiers de test : `test/domain/reconciliation/bank_status_test.dart`
- Lancer : `timeout 120 flutter test test/domain/reconciliation/bank_status_test.dart`
- En échec : 1 fichier, 19 tests (10 `bankStatus`, 8 `bestMatch`, 1 `bankCounts`), tous par erreur de compilation : `lib/domain/reconciliation/bank_status.dart` n'existe pas (`BankStatus`, `bankStatus`, `bestMatch`, `bankCounts`, `BankCounts`).
  - Signature attendue : `bankCounts(Iterable<Transaction> entries, Iterable<BankTransaction> bank, {required DateTime today}) -> BankCounts`, pour un seul compte lié ; `coverageStart` = plus ancienne date de `bank`.
  - Le test `bankCounts` transcrit le Compte courant de la maquette en fixture Dart pur (pas de base, pas de DemoData). Écart avec le critère : avec les règles du ticket il donne **3 en attente, 0 introuvable, 5 non saisies**. Les 2 introuvables de la maquette sont Monoprix (importée non liée) et Salle de sport (31 oct., avant la couverture du 1er nov.), que le ticket exclut. Le test attend 0 ; le critère « 2 introuvables » est à corriger (ou la maquette).

## Green

- Fichiers : `lib/domain/reconciliation/bank_status.dart` (nouveau), `GLOSSARY.md`
- Changement : `BankStatus`, `bankStatus`, `bestMatch`, `BankCounts`, `bankCounts` en Dart pur ; section Banque du glossaire mise à jour (Associations, Statut bancaire, Rapprochement « liée à la banque »).
- Suite : fichier rouge 19/19.
- Questions ouvertes : aucune

## Comments

Le critère « 2 introuvables » sur le Compte courant de la maquette contredisait les règles du ticket et du spec. La maquette (`txStatus`) n'applique pas deux exclusions. Monoprix (−38,75, 21 nov.) est importée non liée. Salle de sport (31 oct.) est antérieure à la couverture bancaire du compte (1er nov.). L'orchestrateur a tranché pour les règles écrites du spec, motivées (« évitent que des années d'historique importé s'affichent Introuvable »), et a corrigé le critère en 3 / 0 / 5. Il faut encore aligner la maquette ou revoir la règle. La review est d'accord.

## Answer

- `lib/domain/reconciliation/bank_status.dart` : `BankStatus`, `bankStatus`, `bestMatch`, `BankCounts` et `bankCounts`, en Dart pur avec `today` en paramètre.
  - `bankStatus` renvoie `null` pour un ajustement, une opération future, un compte non lié, une opération antérieure à `coverageStart` ou une importée non liée. Sinon : `linked` si l'opération a une `bankReference`, `pending` jusqu'à 5 jours, `absent` au-delà.
  - `bestMatch` cherche le même montant exact à ±3 jours. Il retient le plus proche, puis le plus récent à égalité. Il n'applique aucun filtre de compte ni de statut.
  - `bankCounts(entries, bank, {today})` porte sur un compte lié. La couverture commence à la plus ancienne transaction bancaire. Le résultat donne les opérations en attente et introuvables, et les transactions bancaires qu'aucune `bankReference` ne porte.
- GLOSSARY.md, section Banque :
  - **Associations** et **Statut bancaire** remplacent Régularisation et Correction d'écart.
  - Dans Rapprochement, « validée » devient « liée à la banque ».
- Décision : le test des compteurs utilise une fixture du Compte courant de la maquette, pas `DemoData`. Les données de démo de l'app ne reproduisent pas la maquette, et les modifier cassait plus de 80 tests. L'alignement de la démo revient aux tickets d'UI (N03 et N06) si besoin.
- Vérifications :
  - `test/domain/reconciliation/bank_status_test.dart` passe ses 20 tests.
  - `just test-summary` passe sans échec : 1492 tests à la première mesure, contre 1473 en baseline. Le chiffre final est 1493 tests, 0 échec.
  - `just lint` est propre et la review rend `ship`.
- Ticket sans UI, donc pas d'E2E.
