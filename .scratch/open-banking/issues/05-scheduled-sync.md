# Synchro au lancement

Status: ready-for-agent
Type: task
Blocked by: B04
UI: oui

Spec: `../spec.md`, ADR 0005

## À faire

- Retirer le réglage « Synchro quotidienne » (interrupteur, `dailySyncProvider`, clés l10n) : pas de synchro en arrière-plan (ADR 0004). « Synchro au lancement » passe activé par défaut.
- Au lancement : si « Synchro au lancement » est activée et que la dernière date de plus de 24 h, demander l'authentification puis `runSync`. Si le verrouillage biométrique de l'app est activé, une seule authentification sert aux deux.
- Authentification refusée ou annulée (`AuthDenied`) : pas de synchro, pas d'erreur bloquante ; la Régularisation affiche la date de la dernière synchro et le bouton « Synchroniser ».
- Les échéances programmées échues (A02) sont matérialisées avant le rapprochement.

## Critères d'acceptation

- [ ] Logique de décision testée avec un `Clock` : 23 h depuis la dernière synchro → pas de synchro au lancement ; 25 h → synchro.
- [ ] `AuthDenied` au lancement → aucune synchro, l'accueil s'affiche normalement.
- [ ] Les Réglages n'ont plus d'interrupteur « Synchro quotidienne ».
- [ ] (humain) Sur le téléphone : ouvrir l'app après 24 h demande l'empreinte et importe les transactions.
