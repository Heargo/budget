# Synchro avec Enable Banking

Status: ready-for-agent
Type: task
Blocked by: B03, Z02, U07
UI: non

Spec: `../spec.md`, ADR 0005

## À faire

- `EnableBankingSource implements BankSource` ; `runSync` l'utilise pour les comptes associés (la `FakeBankSource` reste pour la démo et les tests).
- Le solde bancaire (`getBalances`, type `CLBD` ou `ITAV`) recale le solde du compte de l'app : l'écart éventuel est signalé dans la régularisation (« Écart de solde »), pas corrigé en silence.
- `AuthDenied` à la signature → la synchro s'arrête sans rien écrire.
- Accès expiré → la synchro s'arrête proprement et la carte Accès bancaire demande un renouvellement.

## Critères d'acceptation

- [ ] Sur réponses enregistrées : les transactions sont importées, dédupliquées et rapprochées comme avec la source simulée.
- [ ] 401 pendant la synchro → état « accès expiré », aucune donnée partielle incohérente (transaction ou tout).
- [ ] (humain) Une synchro réelle importe les transactions du jour.
