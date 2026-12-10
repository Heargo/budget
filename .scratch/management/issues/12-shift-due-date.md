# Décaler l'échéance d'un paiement programmé

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (toutes les sections)

## À faire

- Domaine : `ScheduledPayment.shift` (échéance d'origine, nouvelle date), dans `copyWith`, avec possibilité de l'effacer. `nextDue` tient compte du décalage. Une fonction pure de `lib/domain/` qui, pour un paiement, une nouvelle date, une portée (`one` / `series`) et `today`, rend le paiement modifié ou une erreur de borne :
  - `one` : pose ou remplace le décalage, ou l'efface si la date redevient celle d'origine ;
  - `series` : `start` = nouvelle date, `CountEnd` réduit aux échéances restantes, `UntilEnd` inchangé, décalage effacé ;
  - paiement « une fois » : `start` = nouvelle date.
  - Bornes : à partir de demain ; `one` avant l'échéance suivante d'origine ; `series` au plus tard le 31/12 de l'année suivante et au plus tard à la date de fin.
- `materializeDueOccurrences` crée l'échéance décalée à sa nouvelle date, une seule fois, puis efface le décalage. La prévision du mois, le solde prévu, « À venir », la liste des paiements programmés et `operations.upcoming` la comptent à la nouvelle date uniquement. En pause, le décalage est ignoré ; à la réactivation, un décalage passé est effacé.
- Données : colonnes `shiftFrom` / `shiftTo` nullables, migration du schéma, dépôt, `drift_schemas`. `backup_codec.dart` écrit et lit le décalage, et lit un fichier sans ce champ.
- `AddScreen(editingScheduled:)` :
  - la pastille date (`Key('add.date')`) affiche la prochaine échéance et ouvre la feuille « Prochaine échéance » (`Key('shiftSheet')`) ;
  - dans la feuille : segments `Key('shiftSheet.scope.one')` / `Key('shiftSheet.scope.series')` (absents pour « une fois »), `CalendarDatePicker` borné, encart d'effet `Key('shiftSheet.effect')`, bouton `Key('shiftSheet.ok')` ;
  - « Enregistrer » applique le décalage avec `updateScheduledPayment` et affiche le message de la spec.
  - Le sélecteur de la saisie (U02 / G02) reste inchangé pour une opération ou une nouvelle saisie.
- Liste Paiements programmés : une échéance décalée montre la nouvelle date et « Décalée · prévue le <from> · <compte> ».
- Libellés fr / en.

## Critères d'acceptation

Horloge au 27/11/2026, `DemoData`.

- [ ] Modifier « Loyer » (mensuel, prochaine échéance le 2 déc.) : la pastille date dit « 2 déc. », pas la première échéance de la récurrence.
- [ ] « Cette échéance », 9 déc. : après Enregistrer, la liste montre « Loyer » au 9 déc. avec « Décalée · prévue le 2 déc. » ; le solde prévu compte −890 € le 9 déc. et rien le 2 déc. ; l'échéance de janvier reste le 2 janv.
- [ ] Horloge au 9 déc., `materializeDueOccurrences` : une opération « Loyer » −890 € datée du 9 déc. est créée, une fois ; le décalage est effacé et la prochaine échéance est le 2 janv. Horloge au 2 déc., rien n'est créé.
- [ ] « Cette échéance » : le 2 janv. et les jours suivants ne sont pas sélectionnables ; le 27 nov. (aujourd'hui) non plus.
- [ ] Décaler encore l'échéance déjà décalée (9 → 12 déc.) garde « prévue le 2 déc. » ; revenir au 2 déc. efface le décalage.
- [ ] « Toute la série », 9 déc. : les prochaines échéances sont 9 déc., 9 janv., 9 févr. ; aucun décalage enregistré ; les loyers déjà créés ne bougent pas.
- [ ] « Toute la série » sur un paiement « après 6 fois » dont 2 sont passées : 4 échéances restent, à partir de la nouvelle date.
- [ ] « Toute la série » au 31 déc. sur un mensuel : l'échéance de février est le 28 févr. 2027.
- [ ] Paiement « une fois » : pas de segments ; la nouvelle date devient son échéance.
- [ ] Virement programmé décalé : le débit et le crédit (solde prévu des deux comptes) passent à la nouvelle date.
- [ ] Paiement en pause avec décalage, réactivé après la date décalée : rien n'est rattrapé, le décalage est effacé.
- [ ] Une sauvegarde exportée puis restaurée garde le décalage ; une sauvegarde sans le champ se restaure sans décalage. La migration garde les paiements existants, sans décalage.
- [ ] E2E : Paiements programmés › Loyer › pastille date › « Cette échéance » › un jour plus tard › Valider › Enregistrer, puis la ligne montre la nouvelle date et « Décalée ».
