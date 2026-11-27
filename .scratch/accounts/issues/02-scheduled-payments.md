# Paiements programmés : liste, ajout, échéances

Status: ready-for-agent
Type: task
Blocked by: A01, S02
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [ ] Compte courant sélectionné : la liste montre Assurance auto (30 nov., « Prélèvement · chaque trimestre »), Salaire (1 déc.), Loyer (2 déc.)… triés par prochaine échéance.
- [ ] « + Ajouter un paiement programmé » ouvre Ajout avec Répétition « Chaque mois » et le compte sélectionné.
- [ ] Use case `materializeDueOccurrences(today)` : avec une horloge au 1er déc., Salaire +2 650 et Virement → Joint sont créés une fois ; un second appel ne crée rien.
- [ ] Supprimer un paiement programmé (balayage + confirmation) n'efface pas les opérations déjà créées.
- [ ] E2E : ajouter un paiement programmé mensuel et le voir dans la liste.

## Comments

- Reprise de la review P01 : `materializeDueOccurrences(today)` doit tourner avant toute prévision (au lancement, puis chaque jour) ; ajouter un test « échéance du jour non matérialisée → matérialisée puis comptée une seule fois dans la prévision ». Se servir de `materializedThrough` (S02).
