# Saisir une opération dans le futur

Status: ready-for-agent
Type: task
Blocked by: G01, G03
UI: oui

Spec: `../spec.md` (Opérations dans le futur)

## À faire

- Pastille date de l'écran Ajout (`Key('add.date')`, U02) : borne haute au 31 décembre de l'année suivante (`Clock`) pour une nouvelle saisie ; « Demain » pour J+1. En modification (S04), borne haute inchangée (aujourd'hui).
- Date future : le bouton Enregistrer devient « Programmer » (`Key('add.save')` inchangée). L'enregistrement crée un paiement programmé, pas une opération :
  - « Une seule fois » : `Recurrence(start: date, interval: 1 mois, end: RecurrenceEnd.count(1))` (l'intervalle est sans effet) ;
  - avec répétition : la récurrence choisie, qui commence à cette date ;
  - type `bill` (dépense), `income` (revenu) ou `transfer` (virement, avec `toAccountId`).
- Cas d'usage dans `lib/application/entry.dart` (par exemple `scheduleEntry`, ou `addTransaction` / `addTransfer` qui délèguent si la date est future), testé dans un `ProviderContainer` avec `Clock` fixe.
- Message de confirmation « Programmé pour le <date courte> ».
- Fréquence « une fois » pour un paiement à une occurrence, dans la liste Programmés (Comptes) et dans l'écran Paiements programmés (G03).
- Écran Opérations (G01) : en tête, ligne `Key('operations.upcoming')` « N opérations à venir » (paiements actifs avec une échéance future sur le compte filtré), qui ouvre l'écran Paiements programmés.

## Critères d'acceptation

- [ ] Au 27/11/2026 : une dépense de 120 € « Cadeau » datée du 15 décembre n'apparaît pas dans les dépenses de novembre ni dans la liste des opérations ; elle apparaît dans « Prélèvements à venir » et dans les paiements programmés avec la fréquence « une fois ».
- [ ] La prévision de décembre et le solde prévu du compte la comptent une fois, au 15 décembre.
- [ ] Horloge au 15 décembre, `materializeDueOccurrences` : l'opération « Cadeau » −120 € est créée une fois, avec `scheduledPaymentId` ; le paiement est ensuite « Terminé ».
- [ ] Un virement futur crée un paiement `transfer` ; un revenu futur un paiement `income`.
- [ ] Dépense future avec répétition mensuelle à partir du 5 janvier : première échéance le 5 janvier.
- [ ] Le 1er janvier de l'année d'après l'année suivante n'est pas sélectionnable ; en modification d'une opération, demain n'est pas sélectionnable.
- [ ] Le bouton dit « Programmer » pour une date future, « Enregistrer » sinon.
- [ ] E2E : programmer une dépense le mois prochain et la voir dans l'écran Paiements programmés.
