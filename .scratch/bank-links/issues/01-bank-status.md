# Statut bancaire d'une opération et liaison automatique (domaine)

Status: ready-for-agent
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

- [ ] Opération non liée d'il y a 5 jours ⇒ `pending` ; de 6 jours ⇒ `absent` ; liée ⇒ `linked`.
- [ ] Ajustement, opération future, compte non lié, opération antérieure à la couverture, importée non liée ⇒ `null`.
- [ ] `bestMatch` : PRLV BASIC FIT −29,90 € du 2 nov. retient « Salle de sport » −29,90 € du 31 oct. (mois précédent) ; CB LECLERC DRIVE −61,30 € du 22 nov. ne retient pas « Courses drive » du 17 nov. (5 jours) ; à 1 et 2 jours, celle à 1 jour ; montant −45,00 contre −54,00 ⇒ aucune.
- [ ] `bestMatch` retient une opération déjà liée ou d'un autre compte si c'est la plus proche.
- [ ] Les compteurs de la démo du Compte courant donnent 3 en attente, 2 introuvables, 5 non saisies (données de la maquette).
