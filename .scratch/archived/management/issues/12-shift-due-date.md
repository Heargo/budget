# Décaler l'échéance d'un paiement programmé

Status: resolved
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

## Baseline

`just test-summary` : 1507 tests, All tests passed!

## Seams

- **Domaine `lib/domain/`, Dart pur, `today` en paramètre** : la fonction publique qui applique un décalage (`one` / `series` / « une fois ») et ses bornes, `ScheduledPayment.nextDue` et les échéances avec décalage, la prévision du mois et le solde prévu, `backup_codec.dart` (écrit, relit, fichier sans le champ). Attrape les règles (échéances restantes de `CountEnd`, fin de mois, bornes, une seule date comptée) ; rate la persistance et l'écran.
- **Cas d'usage `lib/application/` dans un `ProviderContainer`, Drift en mémoire, `Clock` fixe** (plus le test de migration du schéma existant) : `updateScheduledPayment` qui persiste le décalage, `materializeDueOccurrences` (création unique à la nouvelle date, décalage effacé), `setScheduledPaymentActive` (décalage passé effacé), virement décalé sur les deux comptes, migration sans décalage. Attrape le stockage et la matérialisation ; rate le rendu.
- **Écrans `AddScreen(editingScheduled:)` et `ScheduledScreen`** en test widget (`pumpApp`, `DemoData`), par les `Key` du ticket, plus le parcours E2E du ticket dans `integration_test/` : attrape la pastille (prochaine échéance), la feuille `shiftSheet` (segments, bornes du calendrier, encart, Valider), le message et la ligne « Décalée » ; rate les cas limites du domaine.

## Red

- Fichiers de test : `test/domain/scheduled_shift_test.dart`, `test/application/scheduled_shift_test.dart`, `test/data/scheduled_shift_migration_test.dart`, `test/ui/screens/add/shift_sheet_test.dart`, `integration_test/shift_due_date_test.dart`
- Lancer : `timeout 120 flutter test test/domain/scheduled_shift_test.dart test/application/scheduled_shift_test.dart test/data/scheduled_shift_migration_test.dart test/ui/screens/add/shift_sheet_test.dart` puis `just e2e-file shift_due_date`
- En échec : les 5 fichiers ne compilent pas (symboles manquants), donc tous leurs tests (domaine 20, application 13, migration 1, widget 12, E2E 1) sont rouges :
  - domaine : `ScheduledPayment.shift` / `copyWith(shift:, clearShift:)`, `lib/domain/recurrence/shift.dart` (`ShiftScope.one|series`, `shiftScheduledPayment(p, to:, scope:, today:)` qui lève une `BudgetError` hors bornes), `nextDue`, prévisions, « À venir » avec décalage
  - application : persistance du décalage (`startDate` stocké = `nextDue` ne doit pas le perdre), matérialisation unique à la date décalée (séquence 27 nov, 2 déc, 9 déc), pause/réactivation, virement décalé, sauvegarde (clés JSON `shiftFrom` / `shiftTo`, `yyyy-MM-dd`)
  - migration v12 → v13 : colonnes `shiftFrom` / `shiftTo` nullables (schéma v13 à générer)
  - widget : pastille = prochaine échéance, feuille `shiftSheet` (segments, bornes du calendrier, encart, Valider), message, indication sous la pastille, ligne « Décalée · prévue le … · <compte> »
  - E2E : parcours Loyer › pastille › Cette échéance › 3 déc. › Valider › Enregistrer › ligne « Décalée »

## Green

- Fichiers : `lib/domain/recurrence/shift.dart` (nouveau), `lib/domain/model/scheduled_payment.dart`, `lib/domain/budget_error.dart` (`ShiftOutOfRange`), `lib/domain/forecast/{month,balance}_forecast.dart`, `lib/domain/dashboard/month_summary.dart`, `lib/domain/backup/backup_codec.dart`, `lib/application/{scheduled,backup}.dart`, `lib/data/db/database.dart` (+ `.g.dart`), `lib/data/repositories/drift_scheduled_payment_repository.dart`, `drift_schemas/drift_schema_v13.json`, `test/data/generated_migrations/{schema,schema_v13}.dart` (générés), `lib/ui/screens/add/{shift_sheet,add_screen}.dart`, `lib/ui/screens/scheduled/scheduled_screen.dart`, `lib/l10n/app_{fr,en}.arb`
- Changement : `ScheduledPayment.shift`, `originalNextDue`, `dueBetween` (échéances à la date décalée, utilisé par prévisions, « À venir » et matérialisation) ; `shiftScheduledPayment` (portées `one` / `series`, bornes, `ShiftOutOfRange`). Schéma v13 (`shiftFrom` / `shiftTo`), dépôt et sauvegarde (clés écrites seulement si un décalage existe, pour garder le contrat v1 octet pour octet). Matérialisation : crée à la date décalée puis efface le décalage ; réactivation : efface un décalage passé. UI : feuille `shiftSheet`, pastille = prochaine échéance, indication et message, ligne « Décalée · prévue le … ».
- Suite : 1559 réussis / 0 échoué (baseline 1507 / 0) ; E2E `shift_due_date` passe ; lint propre.
- Questions ouvertes : aucune (`test/data/generated_migrations/schema.dart` est modifié par `just gen`, fichier généré et non un test rouge).

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/domain/model/scheduled_payment.dart (`dueBetween`) — boucle sur `recurrence.occurrence(k)` depuis k=0 à chaque appel, coût croissant avec l'ancienneté des paiements — partir de `originalNextDue` ou de l'index de `materializedThrough`.
  - lib/ui/screens/add/add_screen.dart (`_shiftMessage`, `_shiftHint`) — logique de message dupliquée (from/to, one-off, scope) dans l'écran — extraire en fonction pure `*_logic.dart` testée, comme le veulent les règles UI.
  - lib/domain/recurrence/shift.dart — `_isOneOff` (`occurrence(1) == null`) est répété dans l'UI (add_screen, shift_sheet) — exposer un getter sur `ScheduledPayment`/`Recurrence`.
  - lib/application/scheduled.dart:~50 — `through` (shift.from si futur) : règle subtile, un commentaire sur le pourquoi aiderait.

## Answer

- **Construit** :
  - `ScheduledPayment.shift` (échéance d'origine → nouvelle date), avec `originalNextDue` et `dueBetween`. Prévisions, « À venir », `operations.upcoming` et matérialisation comptent l'échéance décalée à sa nouvelle date seulement.
  - `shiftScheduledPayment` (`lib/domain/recurrence/shift.dart`) : portées `one` / `series`, paiement « une fois » et bornes, qui lèvent `ShiftOutOfRange`.
  - Base : schéma v13 (`shiftFrom` / `shiftTo`), dépôt et sauvegarde (clés écrites seulement s'il y a un décalage).
  - Application : la matérialisation crée l'échéance décalée puis efface le décalage ; la réactivation efface un décalage passé.
  - UI : feuille `shiftSheet` (`lib/ui/screens/add/shift_sheet.dart`). La pastille montre la prochaine échéance, avec l'indication et le message de la spec. La liste montre « Décalée · prévue le … ».
- **Décisions** :
  - Le décalage est le record `({DateTime from, DateTime to})?`.
  - Un paiement « une fois » passe par la portée `series`.
  - La sauvegarde n'écrit `shiftFrom` / `shiftTo` que si un décalage existe : le format v1 reste identique octet pour octet pour les autres paiements.
- **Vérifié** :
  - `just test-summary` : 1559 tests, tous verts (baseline 1507).
  - `just lint` est propre.
  - `just e2e-summary` passe en entier (62 tests), dont `shift_due_date`.
  - Pas de capture d'écran : `just shot` échoue sur Linux desktop (déjà noté pour N06).
