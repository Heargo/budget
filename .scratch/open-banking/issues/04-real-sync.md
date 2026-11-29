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

## Comments

- (B02, 2026-11-29) Reporté de B02 : remplacer le `FakeBankSource` par défaut de `bankSourceProvider` (`lib/application/providers.dart`) par la source Enable Banking quand l'accès est configuré, et lever une erreur hors tests/démo si aucune source réelle n'est configurée. La doc officielle de l'API n'a pas pu être revérifiée (réseau bloqué dans le conteneur de dev) : les formes JSON de `test/fixtures/enable_banking/` restent à confronter à la vraie API.
- (B03, 2026-11-29) La carte Accès bancaire affiche « Accès actif » même après `valid_until` dépassé (seule l'alerte d'accueil le couvre) : l'état « accès expiré » de ce ticket doit aussi s'appuyer sur l'horloge, pas seulement sur un 401. `renew` ne rouvre pas l'association des comptes (`uid` supposés stables) : à vérifier au premier essai réel.
