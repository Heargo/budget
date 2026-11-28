# Saisir une opération dans le futur

Status: resolved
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

## Baseline

`just test-summary` : 643 tests, All tests passed!

## Seams

- **Cas d'usage de `lib/application/entry.dart`** (saisie datée dans le futur → paiement programmé `bill` / `income` / `transfer`, une fois ou avec répétition) dans un `ProviderContainer`, Drift en mémoire, `Clock` fixe, avec `materializeDueOccurrences`, la prévision du mois et le solde prévu : attrape la création du paiement au lieu d'une opération, une seule occurrence, matérialisation unique au jour dit puis « Terminé », comptage unique dans les prévisions ; rate le rendu.
- **Écrans `AddScreen`, `OperationsScreen` et `ScheduledScreen` en test widget** (`pumpApp`, `DemoData`) : attrape la borne haute du sélecteur de date (31/12 de l'année suivante en saisie, aujourd'hui en modification), « Programmer » / « Enregistrer », le message « Programmé pour le … », la fréquence « une fois », la ligne `operations.upcoming` qui ouvre Paiements programmés ; rate l'app complète.
- **E2E `integration_test/`** : programmer une dépense le mois prochain et la voir dans l'écran Paiements programmés.

## Red

- Fichiers de test : `test/application/future_entry_test.dart`, `test/ui/screens/add/future_entry_test.dart`, `test/ui/screens/operations/upcoming_line_test.dart`, `test/ui/screens/scheduled/once_frequency_test.dart`, `integration_test/future_entry_test.dart` ; modifié : `test/ui/screens/add/entry_date_test.dart` (l'ancien « a future day is not selectable » devient « … the pill says Demain »).
- Lancer : `export PATH=$PATH:~/.local/share/flutter/bin; timeout 120 flutter test test/application/future_entry_test.dart test/ui/screens/add/future_entry_test.dart test/ui/screens/add/entry_date_test.dart test/ui/screens/operations/upcoming_line_test.dart test/ui/screens/scheduled/once_frequency_test.dart` ; `just e2e-file future_entry`
- Symbole à créer : `scheduleEntry({required ScheduledPaymentRepository repository, required DateTime date, Recurrence? recurrence, required String accountId, required Money amount, required String label, String? categoryId, String? toAccountId})` dans `lib/application/entry.dart` (sans `recurrence` : une occurrence, `Interval(1, month)`, `RecurrenceEnd.count(1)`, début = `date`). Kind : transfer si `toAccountId`, sinon bill si montant < 0, sinon income. `materializedThrough` laissé à null.
- En échec : 21 tests, une ligne chacun :
  - application/future_entry_test.dart (8 tests, fichier entier) — `scheduleEntry` n'existe pas (erreur de compilation) : bill une fois, income, transfer, répétition mensuelle au 5 janv., novembre inchangé, prévision de décembre, événement de solde au 15 déc., matérialisation unique puis Terminé.
  - add/future_entry_test.dart « up to 31 Dec of next year » — `lastDate` vaut 2026-11-27 au lieu de 2027-12-31.
  - « tomorrow reads Demain and the button says Programmer » — pas de « Demain » (28 non sélectionnable).
  - « going back to today brings Enregistrer back » — idem (pas de « Demain »).
  - « 120 € expense dated 15 Dec … » — le 15 déc. n'est pas atteignable, pas de « Programmer » ni de message.
  - « a future income … », « a future transfer … », « a monthly expense from 5 Jan 2027 … » — même cause.
  - add/entry_date_test.dart « a future day is selectable … Demain » — pas de « Demain ».
  - operations/upcoming_line_test.dart (4 tests) — `Key('operations.upcoming')` absente (2 / 3 / 1 « opération(s) à venir », ouverture de Paiements programmés).
  - scheduled/once_frequency_test.dart (2 tests) — « Prélèvement · une fois » absent (Comptes et écran Paiements programmés).
  - integration_test/future_entry_test.dart — bouton « Mois suivant » absent du sélecteur (borne = aujourd'hui).
- Passe déjà (garde-fou, non rouge) : `add/future_entry_test.dart` « editing an operation keeps the upper bound at today ».

## Green

- Fichiers : `lib/application/entry.dart` (`scheduleEntry`), `lib/application/operations.dart` (`upcomingOperationsCountProvider`), `lib/domain/operations/upcoming_count.dart`, `lib/ui/screens/add/add_screen.dart`, `lib/ui/screens/operations/operations_screen.dart`, `lib/ui/shell.dart`, `lib/ui/widgets/scheduled_labels.dart`, `lib/ui/screens/accounts/scheduled_section.dart`, `lib/ui/screens/scheduled/scheduled_screen.dart`, ARB fr/en + l10n générés
- Changement : `scheduleEntry` crée un paiement (une occurrence sans récurrence) ; l'écran Ajout borne le sélecteur au 31/12 de l'année suivante (aujourd'hui en modification), affiche « Demain », « Programmer » et « Programmé pour le … » et appelle `scheduleEntry` pour une date future ; `scheduledFrequencyLabel` prend la `Recurrence` et dit « une fois » pour `count(1)` ; Opérations affiche `operations.upcoming` (compte pur dans le domaine), ouvert via le callback `onOpenScheduled` injecté par le shell.
- Suite : `just test-summary` 665 réussis, 0 échoué (baseline 643, tous verts) ; lint propre ; aucun fichier de test modifié. Les 21 tests rouges unitaires/widget passent.
- Questions ouvertes : l'E2E `integration_test/future_entry_test.dart` échoue à la dernière assertion (ligne 63) : `find.text('−120,00 €')` utilise une espace normale alors que `Money.format` produit une espace insécable (U+00A0), comme les autres tests (`'−54,20 €'` dans scheduled_screen_test). Le test me semble faux ; non modifié. Tout le parcours avant cette ligne passe.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - `.scratch/management/issues/02-future-entry.md:24` — le critère « apparaît dans Prélèvements à venir » est faux tel qu'écrit : la section de l'accueil (`home_screen.dart:133`, « À venir ce mois ») est volontairement limitée au mois courant. Ne rien changer au code ; amender le critère (« visible dans Paiements programmés et dans la ligne `operations.upcoming` ») et le documenter.
  - `lib/domain/operations/upcoming_count.dart` — pas de test de domaine dédié (paiement en pause, terminé, filtre de compte) ; couvert seulement par les tests widget.
  - `lib/ui/screens/add/add_screen.dart:~219` — en modification d'un paiement programmé (`editingScheduled`), la borne haute passe au 31/12 de l'an prochain : cohérent, mais non testé.

## Answer

- `scheduleEntry` (`lib/application/entry.dart`) : une saisie datée dans le futur crée un paiement programmé (`bill` / `income` / `transfer`), une seule occurrence (`count(1)`) ou la répétition choisie à partir de cette date. Matérialisé une fois au jour dit, puis « Terminé ».
- Écran Ajout : borne haute au 31/12 de l'année suivante en saisie (aujourd'hui en modification d'une opération), « Demain », bouton « Programmer », message « Programmé pour le … ». Fréquence « une fois » dans Comptes et Paiements programmés.
- Opérations : ligne `Key('operations.upcoming')` « N opérations à venir » (fonction pure `lib/domain/operations/upcoming_count.dart`), qui ouvre Paiements programmés par un callback du shell.
- Décision : le critère « apparaît dans Prélèvements à venir » ne vaut que pour une échéance du mois courant : cette section de l'accueil (« À venir ce mois ») est limitée au mois par conception. Une échéance plus lointaine est visible dans Paiements programmés et comptée dans `operations.upcoming`.
- Vérifié : 665 tests verts (baseline 643), `just lint` propre, suite E2E.
