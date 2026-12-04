# Historique bancaire local et cas d'usage : lier, délier, ajouter

Status: ready-for-agent
Type: task
Blocked by: N01
UI: non

Spec : `../spec.md` (Note technique ; Lien opération ↔ transaction bancaire ; Ajouter comme nouvelle opération).

## À faire

- **Historique** : un provider qui suit (`Stream`, Drift) les transactions bancaires **stockées localement** (`BankTransactions`), tous comptes et tous statuts, avec l'opération qui porte chaque référence. **Aucun appel à `BankSource`** : l'historique ne change qu'à la synchro (bouton ou synchros automatiques existantes).
- **Lier** `(bankRef, entryId)` :
  - défait l'ancien lien des deux côtés ;
  - passe l'opération en `matched`, sauf `bank`, sans toucher à sa date ;
  - prend le montant de la banque **seulement** si l'appelant le demande (`correctAmount`), sinon lève une erreur typée si les montants diffèrent ;
  - met la transaction bancaire `done` et l'ancienne `pending`.
- **Délier** `(bankRef)` : retire la `bankReference`, `matched` repasse en `manual`, la transaction redevient `pending`.
- **Ajouter depuis la banque** `(bankRef)` : opération `bank`, liée, au montant, à la date et au compte de la banque, avec le libellé `normalizeLabel`. Catégorie : règle apprise, sinon Divers (dépense) ou Autre revenu (revenu). Refusé si la transaction est déjà liée.
- **Annuler** : chaque action rend de quoi revenir à l'état d'avant, pour le toast « Annuler » des écrans. Une seule transaction Drift par action.
- **Données de démo** : `DemoData` et `DemoBankSource` reprennent celles de la maquette (`BANK_HIST` et les opérations de `docs/product/maquette/index.html`, dont « Salle de sport » le 31 oct. et « Courses drive » le 17 nov.), stockées en base comme après une synchro. Les critères des tickets N03 à N06 s'appuient sur ces chiffres.
- Migration Drift : les transactions `ignored` repassent `pending`, puis le statut `ignored` disparaît du code.

## Code à supprimer dans ce ticket

- `settle(..., ignored:)`, `ignoredReferences`, la valeur `ignored` et ses usages.
- `matchEntryToBank` (`lib/application/sync.dart`) s'il fait doublon avec Lier : le rapprochement de la synchro appelle le nouveau cas d'usage.
- Tests qui figent ces symboles.

Une recherche des symboles retirés ne renvoie rien dans `lib/`, `test/` ni `integration_test/`.

## Critères d'acceptation

- [ ] Ouvrir l'historique n'appelle jamais `BankSource` (source simulée qui échoue si on l'appelle).
- [ ] Une synchro qui importe une transaction ⇒ le flux de l'historique émet la nouvelle ligne.
- [ ] Lier une transaction déjà liée à une autre opération ⇒ l'ancienne opération n'a plus de référence et repasse en `manual`. Jamais deux opérations avec la même `bankReference`.
- [ ] Lier −45,00 € à −54,00 € sans `correctAmount` ⇒ erreur, rien n'est écrit ; avec ⇒ l'opération vaut −54,00 € et le solde baisse de 9,00 €.
- [ ] Ajouter CB SNCF CONNECT PARIS ⇒ opération « SNCF Connect » en Transport (règle `CB SNCF*`), liée, de source `bank`.
- [ ] Annuler après chaque action ⇒ état strictement identique à avant.
