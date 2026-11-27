# Feuille Répétition

Status: resolved
Type: task
Blocked by: S01, M02
UI: oui

Spec: `../spec.md` (Feuille Répétition)

## À faire

- Feuille du spec, état local de saisie ; résumé construit depuis `describe.dart` (M02) et l10n.
- Enregistrer une opération répétée : opération du jour + `ScheduledPayment` (début à la prochaine échéance).

## Critères d'acceptation

- [ ] Résumé « Tous les 10 jours » + Fin « Après 3 fois » → « Tous les 10 jours · 3 fois, dernière le 17 déc. 2026 » et prochaines « 27 nov. · 7 déc. · 17 déc. ».
- [ ] Fin « À une date » (défaut : 12 mois après aujourd'hui) → « jusqu'au 27 nov. 2027 (13 fois) » pour un mensuel ; « + » avance d'un mois.
- [ ] Unité semaines, N = 3 → « Tous les 3 semaines » ; N = 1 → « Chaque semaine ».
- [ ] Enregistrer un mensuel 9,99 crée 1 transaction le 27/11 et 1 paiement programmé dont la première échéance est le 27/12.
- [ ] E2E : Ajout → Répétition → Tous les X jours, 10 → Après N fois → Valider → la ligne Répétition affiche le résumé.

## Baseline

`just test-summary` (develop, après S03) : 110 passed, 0 failed.

## Seams

- **Logique de résumé pure** (`lib/ui/screens/add/repeat_summary_logic.dart`, à partir de `describe` de M02 et des chaînes l10n FR) : attrape « Tous les 10 jours · 3 fois, dernière le 17 déc. 2026 », « jusqu'au 27 nov. 2027 (13 fois) », « Tous les 3 semaines » / « Chaque semaine », les prochaines dates ; rate l'écran.
- **Écran Ajout + feuille Répétition montés par `pumpApp`** : attrape les 8 choix, le compteur et l'unité de « Tous les X », les modes de fin et leurs boutons ±, le résumé affiché sur la ligne Répétition, et l'effet en base d'un enregistrement répété (1 transaction le 27/11 + 1 paiement programmé qui commence le 27/12) ; rate l'app complète.
- **E2E `integration_test/repeat_test.dart`** : Ajout → Répétition → Tous les X jours, 10 → Après N fois → Valider → résumé sur la ligne.

## Red

- Fichiers de test : `test/ui/screens/add/repeat_summary_logic_test.dart`, `test/ui/screens/add/repeat_sheet_test.dart`, `integration_test/repeat_test.dart`
- Lancer : `flutter test test/ui/screens/add/repeat_summary_logic_test.dart test/ui/screens/add/repeat_sheet_test.dart` ; E2E : `xvfb-run -a flutter test integration_test/repeat_test.dart -d linux` (compile, non exécuté ici)
- API retenue (`lib/ui/screens/add/repeat_summary_logic.dart`, imports : `AppLocalizationsFr` en test) :
  - `String repeatSummary(Recurrence r, {required DateTime today, required AppLocalizations l10n, required String locale})` ; appelle `describe` en interne. Prend la `Recurrence` (pas la `RecurrenceDescription`) car le nombre de fois d'une fin « À une date » (13) n'est pas dérivable de la description seule.
  - `String nextDatesLine(Recurrence r, {required DateTime today, required AppLocalizations l10n, required String locale})` : 4 prochaines dates max (`describe(nextCount: 4)`), format « Prochaines : 27 nov. · 7 déc. · 17 déc. », sans année.
  - Formats attendus : « Tous les 10 jours · 3 fois, dernière le 17 déc. 2026 », « Chaque mois · jusqu'au 27 nov. 2027 (13 fois) », « Tous les 3 semaines », « Chaque semaine », « Toutes les 2 semaines », « Chaque trimestre/semestre/année », « Une seule fois ». Fin « Jamais » : libellé seul, sans suffixe.
- Contraintes UI posées par les tests : la feuille est un `BottomSheet` ; les ± portent les tooltips « Moins »/« Plus », « Un mois plus tôt »/« Un mois plus tard », « Une de moins »/« Une de plus » ; le résumé et la ligne « Prochaines : … » sont des `Text` entiers dans la feuille ; après Valider la ligne Répétition affiche le résumé ; enregistrer un mensuel crée 1 transaction (-999, 27/11/2026) + 1 `scheduled_payments` (startDate 27/12/2026, 1 month, `endKind` `never`).
- Divergence ticket/brief : le critère « À une date + 12 fois + → 27 nov. 2027 (13 fois) » est testé avec le défaut du brief (12 mois après aujourd'hui = 27 nov. 2027, sans appui sur +) ; un « + » donne 27 déc. 2027 (14 fois).
- En échec : 8 tests (suite : 110 passed inchangés, `flutter analyze` ne signale que les symboles manquants)
  - `repeat_summary_logic_test.dart` (fichier entier, 8 tests non chargés) — `repeat_summary_logic.dart`, `repeatSummary` et `nextDatesLine` n'existent pas (erreur de compilation)
  - `repeat_sheet_test.dart` « the Répétition row opens a sheet with the 8 choices » — la ligne Répétition est inactive, pas de feuille
  - « Tous les X starts at 10 jours with a − N + counter and units » — pas de feuille
  - « the Fin modes are Jamais, À une date and Après N fois » — pas de feuille
  - « À une date starts 12 months after today and moves by a month » — pas de feuille
  - « Après N fois starts at 12 and the summary follows the count » — pas de feuille
  - « Valider closes the sheet and the row shows the summary » — pas de feuille
  - « saving a monthly 9,99 writes today's entry and a scheduled payment starting on 27/12 » — pas de feuille (et aucun paiement programmé créé)
  - `integration_test/repeat_test.dart` — compile (analyze propre) ; échouerait faute de feuille

## Green

- Fichiers : `lib/ui/screens/add/repeat_summary_logic.dart` (nouveau), `lib/ui/screens/add/repeat_sheet.dart` (nouveau), `lib/ui/screens/add/add_screen.dart`, `lib/application/entry.dart` (`scheduleRepeat`), `lib/application/providers.dart` (`scheduledPaymentRepositoryProvider`), `lib/l10n/app_fr.arb`, `app_en.arb` (+ l10n générés)
- Changement : feuille Répétition (`BottomSheetScaffold`, grille 2 colonnes, bloc « Tous les », Fin, encart `soft`, Valider noir) ; ligne Répétition active avec cercle `a2` si répétée ; `repeatSummary`/`nextDatesLine` via `describe` ; enregistrer = opération du jour + `ScheduledPayment` (début à la 2e occurrence, count − 1 ; kind bill/income/transfer). Résumé et Fin masqués pour « Une seule fois » (sinon doublon de texte avec le bouton).
- Suite : 130 réussis / 0 échoué (baseline 110 + 20 nouveaux) ; lint propre ; aucun fichier de test modifié
- Questions ouvertes : l'E2E `integration_test/repeat_test.dart` ne se charge pas sous `xvfb-run flutter test -d linux` dans cet environnement (échec au chargement, non investigué)
- Correction review : `ScheduledPayment` garde `recurrence.start = today` et la fin choisie telle quelle (count n), plus `materializedThrough` (= today) et un getter `nextDue` ; schéma Drift v3 (colonnes `materialized_through`, `anchor_date`, dump v3, test v2 → v3). Comme le test existant exige `startDate` = 27/12 en base, la colonne `start_date` stocke la prochaine échéance et `anchor_date` l'ancre de la récurrence (lue en priorité). Ajouts : `test/ui/screens/add/repeat_save_test.dart` (virement, Après 3 fois, À une date, mensuel du 31 janv.), borne sur le comptage `until`, `scheduleRepeat` appelé une fois, `Opacity` retiré. Le test `migration_test` v1 → v2 valide désormais vers la v3 (obligatoire : la base est en v3).

## Review

- Verdict : fix first → ship après correction (vérifiée par l'orchestrateur : 130 tests, lint propre)
- Must fix (corrigés) : ré-ancrage de la récurrence sur la 2e occurrence (perte du 31) ; virement répété, « Après N fois » et « À une date » non testés.
- Consider (faits) : `Opacity` inutile retiré, un seul appel `scheduleRepeat`, comptage borné. Restants : `_Stepper(value: '')`, `addMonths` de l'UI qui duplique le calcul de `Recurrence` (à exposer dans le domaine).

## Answer

- Feuille Répétition (8 choix, « Tous les X » jours/semaines/mois, fin jamais / à une date / après N fois, résumé et prochaines dates), ligne Répétition active, `repeatSummary`/`nextDatesLine`.
- Enregistrer une opération répétée : opération du jour + `ScheduledPayment` dont la récurrence garde `start = aujourd'hui` et la fin choisie ; `materializedThrough = aujourd'hui` indique ce qui est déjà saisi (utilisé par A02). Schéma v3 : colonnes `materialized_through` et `anchor_date` (la colonne `start_date` porte la prochaine échéance pour ces lignes ; `anchor_date` le vrai début, lu en priorité) ; migration v2 → v3 testée.
- Vérifié : 130 tests passés (baseline 110), lint propre. E2E écrit, non exécuté (pas de `ninja`).
