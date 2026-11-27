# Paiements programmés : liste, ajout, échéances

Status: resolved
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

## Baseline

`just test-summary` (develop, 3ce1332) : 169 passed, 0 failed.

## Seams

- **Cas d'usage `materializeDueOccurrences(today)`** dans un `ProviderContainer` (base démo, horloge réglable) : attrape la création unique des échéances arrivées (Salaire +2 650 et Virement → Joint au 1er déc., en paire de virement), la mise à jour de `materializedThrough`, l'idempotence, et la prévision qui compte une fois une échéance du jour matérialisée (reprise de la review P01) ; rate l'UI.
- **Écran Comptes monté par `pumpApp`** : attrape la liste des paiements programmés du compte sélectionné triée par prochaine échéance (pastille jour + mois, libellé, « <type> · <fréquence> », montant), « + Ajouter un paiement programmé » qui ouvre Ajout avec Répétition « Chaque mois » et ce compte, et la suppression par balayage + confirmation sans effacer les opérations déjà créées ; rate l'app complète.
- **E2E `integration_test/scheduled_test.dart`** : ajouter un paiement programmé mensuel et le voir dans la liste.

## Red

- Fichiers de test : `test/application/materialize_due_occurrences_test.dart`, `test/ui/screens/accounts/scheduled_payments_test.dart`, `integration_test/scheduled_test.dart` ; `test/helpers/pump_app.dart` gagne un paramètre `now` (jour de l'horloge fixe).
- Lancer : `flutter test test/application/materialize_due_occurrences_test.dart` ; un par un : `flutter test test/ui/screens/accounts/scheduled_payments_test.dart --plain-name "<début du nom>"` ; E2E : `xvfb-run -a flutter test integration_test/scheduled_test.dart -d linux` (non exécutable ici, `flutter analyze integration_test` passe).
- API attendue :
  - `lib/application/scheduled.dart` : `Future<void> materializeDueOccurrences(Ref ref, DateTime today)` (`today` = jour sans heure). Règle : crée les occurrences de chaque paiement dans `(materializedThrough ?? today − 1 jour, today]`, puis fixe `materializedThrough = today` pour tous les paiements (même sans occurrence : sinon un paiement jamais matérialisé ne rattraperait rien). Au 27/11 la démo ne crée rien ; après un 2e appel au 01/12, Salaire (+265000, sp-02), Virement → Joint (paire -40000 / +40000, même `transferId`, sp-03) et le prélèvement du 30/11 (sp-01) sont créés ; seconde exécution : rien. Opérations : date = échéance, source `manual`, `scheduledPaymentId`, libellé et catégorie du paiement. À appeler au lancement de l'app (`Shell`/`BudgetApp`) puis chaque jour ; `addTransfer` du dépôt devra accepter un `scheduledPaymentId`.
  - Suppression : un `delete(String id)` sur `ScheduledPaymentRepository` (ne touche pas aux opérations).
  - UI Comptes : section « Programmés · <nom du compte> », une ligne par paiement avec `Key('scheduled.<id>')` (pastille = deux textes, jour « 30 » puis mois « nov. » ; libellé ; « <type> · <fréquence> » ; montant `Money.format` avec signe, revenu « +2 650,00 € »), triée par `nextDue` (ex æquo : ordre du dépôt), `Dismissible` (balayage vers la gauche) avec dialogue « Supprimer ce paiement programmé ? » (boutons « Annuler » / « Supprimer »), bouton « + Ajouter un paiement programmé » qui ouvre `AddScreen` avec Répétition « Chaque mois » et le compte sélectionné.
  - Libellés : types Prélèvement / Revenu / Virement programmé / Abonnement ; fréquences chaque mois / chaque trimestre / tous les 2 mois / chaque semaine / toutes les 2 semaines / chaque année.
- En échec : 21 tests (9 application + 11 widget + 1 E2E)
  - `materialize_due_occurrences_test.dart` : 9 tests (ne compile pas) — `application/scheduled.dart` et `materializeDueOccurrences` n'existent pas : rien créé au 27/11 + `materializedThrough` ; 1er déc. sans appel préalable ; Salaire +2 650 € ; paire Virement → Joint ; prélèvement du 30/11 rattrapé ; `materializedThrough`/`nextDue` ; idempotence ; rattrapage Panier bio 3/10/17 déc. ; échéance du jour comptée une fois dans la prévision (P01).
  - `scheduled_payments_test.dart` : 11 tests widget, un par comportement — liste triée du compte courant ; Assurance auto ; Salaire ; Virement → Joint et Loyer ; fréquences FR (tous les 2 mois, abonnement) ; sélection Compte joint ; Livret A ; « + Ajouter un paiement programmé » ; balayage + annulation ; suppression confirmée qui garde l'opération ; matérialisation au lancement le 3 déc. : 10 échouent faute de section/lignes `scheduled.*` (StateError « No element ») sauf le dernier (aucune opération `sp-10` créée au lancement, longueur 0 au lieu de 1).
  - `integration_test/scheduled_test.dart` : 1 test — échouera sur « Programmés · Compte courant » absent (non exécuté).

## Green

- Fichiers : `lib/application/scheduled.dart` (nouveau), `lib/ui/screens/accounts/scheduled_section.dart` (nouveau), `lib/ui/screens/accounts/accounts_screen.dart`, `lib/ui/screens/add/add_screen.dart`, `lib/ui/screens/add/repeat_summary_logic.dart`, `lib/ui/shell.dart`, `lib/domain/{scheduled_payment,transaction}_repository.dart`, `lib/data/repositories/drift_{scheduled_payment,transaction}_repository.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `materializeDueOccurrences` (occurrences dans `(materializedThrough ?? today−1, today]`, paire de virement, puis `materializedThrough = today`), lancé une fois par le `Shell` via `launchMaterializationProvider`. Section « Programmés · <compte> » (lignes `Dismissible` + confirmation, bouton tireté « + Ajouter… » → `AddScreen(startRepeating, accountId)`). Dépôts : `ScheduledPaymentRepository.delete` et `getAll` (lecture unique : un `watchAll().first` ne se résout pas sous le temps simulé des tests widget et bloque la fermeture de la base), `addTransfer(scheduledPaymentId)`. L'écran Comptes passe de `ListView` à `SingleChildScrollView` + `Column` (toutes les lignes existent dans l'arbre).
- Suite : 189 réussis, 0 échoué (baseline 169 + 20 nouveaux tests unitaires/widget) ; lint propre ; E2E non exécuté ici.
- Questions ouvertes : aucune
- Correction review : `ScheduledPaymentRepository.materialize(payment, transactions, through)` écrit les opérations (paires de virement comprises) et avance `materializedThrough` dans un seul `db.transaction` (test d'atomicité : échec à la 2e opération, rien d'écrit, `materializedThrough` inchangé) ; `ScheduledPayment.copyWith` ; transfert sans `toAccountId` ignoré avec commentaire (testé) ; `monthForecastProvider` attend `launchMaterializationProvider.future` (les erreurs restent dans l'état du provider) ; `DashedBorderPainter` dans `lib/ui/widgets/dashed_border_painter.dart` ; clés ARB `scheduledFreq*` (plus de mise en minuscule). Suite : 191 réussis, 0 échoué ; lint propre.

## Review

- Verdict : fix first → ship après correction (vérifiée par l'orchestrateur : 191 tests, lint propre)
- Must fix (corrigé) : matérialisation non atomique → `ScheduledPaymentRepository.materialize` dans une transaction Drift, test d'échec au milieu.
- Consider (faits) : `copyWith`, virement sans `toAccountId` ignoré, prévision qui attend la matérialisation du lancement, `DashedBorderPainter` dans `lib/ui/widgets/`, clés ARB des fréquences. Restant : passage de `ListView` à `SingleChildScrollView` dicté par les tests (acceptable à cette taille de page) ; le « chaque jour » de la matérialisation est fait en B05.

## Answer

- Section « Programmés · <compte> » (liste triée par prochaine échéance, suppression par balayage + confirmation, « + Ajouter un paiement programmé »), `materializeDueOccurrences` atomique au lancement (fenêtre `(materializedThrough ?? veille, aujourd'hui]`, paires de virement), prévision qui l'attend.
- Vérifié : 191 tests passés (baseline 169), lint propre. E2E écrit, non exécuté (pas de `ninja`).
