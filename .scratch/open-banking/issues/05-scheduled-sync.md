# Synchro quotidienne et au lancement

Status: ready-for-agent
Type: task
Blocked by: B04
UI: non

Spec: `../spec.md`, ADR 0005

## À faire

- `workmanager` : tâche périodique quotidienne (vers 06:00, contrainte réseau) si « Synchro quotidienne » est activée ; annulée sinon.
- Au lancement : `runSync` si « Synchro au lancement » est activée et que la dernière date de plus de 24 h.
- Notification locale si de nouveaux items sont à vérifier (« 3 opérations à vérifier »), qui ouvre la Régularisation.
- Les échéances programmées échues (A02) sont matérialisées avant le rapprochement.

## Critères d'acceptation

- [ ] Logique de décision testée avec un `Clock` : 23 h depuis la dernière synchro → pas de synchro au lancement ; 25 h → synchro.
- [ ] Désactiver la synchro quotidienne annule la tâche (fake du planificateur).
- [ ] (humain) La synchro tourne seule pendant la nuit sur le téléphone.
