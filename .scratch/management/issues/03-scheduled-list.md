# Paiements programmés : liste, modification, pause

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Paiements programmés)

## À faire

- Domaine : `ScheduledPayment.active` (défaut `true`, dans `copyWith`). Données : colonne Drift non nulle, défaut vrai, migration du schéma (5 → 6) ; dépôt et `drift_schemas` à jour. Sauvegarde (`backup_codec.dart`) : écrit `active`, lit un fichier sans ce champ comme actif ; version du format inchangée.
- Un paiement en pause est ignoré par `materializeDueOccurrences`, la prévision du mois, le solde prévu, « Prélèvements à venir » (accueil) et la section Programmés de Comptes.
- Cas d'usage `setScheduledPaymentActive(id, active)` : en réactivant, `materializedThrough` = veille de aujourd'hui (`Clock`), pour ne pas rattraper la pause. `updateScheduledPayment(payment)` : remplace le paiement, opérations déjà créées inchangées.
- Nouvel écran `lib/ui/screens/scheduled/scheduled_screen.dart`, poussé depuis Comptes par « Tout voir » (`Key('scheduled.all')`) dans l'en-tête de la section Programmés.
  - Pastilles de compte (`Key('scheduledList.account.<id>')`, « Tous » par défaut).
  - Groupes « Actifs » (par prochaine échéance), « En pause », « Terminés » (`nextDue == null`, repliés derrière `Key('scheduledList.ended')`).
  - Ligne `Key('scheduledList.row.<id>')` : pastille date, libellé, « <type> · <fréquence> », compte, montant ; interrupteur `Key('scheduledList.row.<id>.switch')` (absent pour un terminé).
  - Toucher une ligne → écran Ajout en mode « Modifier le paiement programmé » (paramètre `editingScheduled:`), prérempli ; Enregistrer appelle `updateScheduledPayment` ; Supprimer avec confirmation (opérations créées conservées).
- Libellés fr / en. Marge basse de U04.

## Critères d'acceptation

- [ ] Comptes › « Tout voir » ouvre la liste : Assurance auto, Salaire, Virement → Joint… triés par prochaine échéance, avec leur compte.
- [ ] Mettre « Assurance auto » en pause : elle passe dans « En pause », disparaît de Comptes et des « Prélèvements à venir », et le solde prévu sur 30 jours augmente de son montant.
- [ ] En pause du 27/11 au 05/12, horloge au 05/12 : réactiver ne crée pas l'échéance du 30/11 ; la suivante sera matérialisée normalement.
- [ ] `materializeDueOccurrences` ne crée rien pour un paiement en pause.
- [ ] Modifier le montant de « Loyer » de 890 € à 910 € : la prochaine échéance et le solde prévu en tiennent compte ; les loyers déjà enregistrés restent à 890 €.
- [ ] Modifier la répétition (mensuelle → trimestrielle) change la fréquence affichée et les prochaines dates.
- [ ] Une sauvegarde exportée puis restaurée garde un paiement en pause ; une sauvegarde sans le champ `active` restaure des paiements actifs.
- [ ] La migration de la base garde les paiements existants, tous actifs.
- [ ] E2E : mettre un paiement en pause depuis la liste, puis le modifier.
