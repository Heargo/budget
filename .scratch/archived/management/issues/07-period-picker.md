# Période affichée : jour, semaine, mois, année

Status: resolved
Type: task
Blocked by: G01, G09
UI: oui

Spec: `../spec.md` (Période affichée : jour, semaine, mois, année)

## À faire

- Domaine : type `Period` (`day`, `week`, `month`, `year` + date de début), `contains(date)`, `next`/`previous`, libellé ; budget d'une période à partir d'un budget mensuel (`budgetFor(period, monthly)`, semaines à cheval sur deux mois incluses). Fonctions pures, `today` en paramètre.
- `lib/application/dashboard/` : `shownMonthProvider` (U03) devient un provider de période ; défaut = mois en cours. Le résumé (`month_summary`) se calcule sur la période ; prévision seulement pour le mois en cours.
- Accueil : le bouton `Key('home.month')` (renommé ou gardé, documenté) ouvre une feuille avec les segments `Key('period.unit.<day|week|month|year>')` et la liste `Key('period.item.<yyyy-MM-dd>')` (date de début). « Revenir à aujourd'hui » `Key('period.today')`.
- Textes de l'accueil selon la période (titre, « Dépensé … », tuiles reste / par jour, « Moyenne par mois » pour l'année).
- Écran Opérations (G01) : même feuille à la place du sélecteur de mois.
- Libellés fr / en (semaine « 23–29 nov. »).

## Critères d'acceptation

- [ ] Au vendredi 27/11/2026 : « Semaine » propose d'abord 23–29 nov. ; « Jour » d'abord aujourd'hui ; aucune période future.
- [ ] Semaine du 23 au 29 nov. : dépensé = dépenses du 23 au 27 ; budget = 7 × budget mensuel / 30.
- [ ] Semaine du 30 nov. au 6 déc. : budget = 1 × (budget / 30) + 6 × (budget / 31).
- [ ] Jour : budget = budget mensuel / jours du mois ; les dernières opérations sont celles du jour.
- [ ] Année 2026 : dépensé = dépenses de 2026, budget × 12, moyenne par mois = dépensé / 11 (au 27/11, mois en cours compris).
- [ ] La prévision n'apparaît que pour le mois en cours.
- [ ] « Revenir à aujourd'hui » ramène au mois en cours ; un redémarrage aussi.
- [ ] Opérations : choisir la semaine en cours filtre la liste sur cette semaine.
- [ ] E2E : passer l'accueil en vue semaine et lire le dépensé de la semaine.

## Baseline

`just test-summary` : 802 tests, All tests passed!

## Seams

- **Domaine et providers** : type `Period` (`contains`, `next` / `previous`, libellé), `budgetFor(period, monthly)` (semaines à cheval sur deux mois), la liste des périodes proposées (aucune future), fonctions pures avec `today` en paramètre ; puis le provider de période et le résumé de l'accueil sur la période dans un `ProviderContainer` (`Clock` fixe au 27/11/2026) : attrape bornes, budgets chiffrés (jour, semaine, mois, année), dépensé et moyenne par mois, prévision seulement pour le mois en cours, défaut = mois en cours ; rate le rendu.
- **Accueil et Opérations en test widget** (`pumpApp`, `DemoData`) par `home.month`, `period.unit.<day|week|month|year>`, `period.item.<yyyy-MM-dd>`, `period.today` et les textes : attrape la feuille, les libellés (« 23–29 nov. »), les textes selon la période, les dernières opérations du jour, le filtre de la liste Opérations sur la semaine ; rate l'app complète.
- **E2E `integration_test/`** : passer l'accueil en vue semaine et lire le dépensé de la semaine.

## Red

- Fichiers de test : `test/domain/dashboard/period_test.dart`, `test/application/dashboard/shown_period_test.dart` (remplace `shown_month_test.dart`, supprimé), `test/ui/screens/dashboard/home_period_test.dart`, `test/ui/screens/operations/operations_period_test.dart`, `integration_test/period_test.dart`. Modifiés car le ticket les contredit (clé `home.monthPicker.<yyyy-MM>` devient `period.item.<yyyy-MM-01>`) : `test/ui/screens/dashboard/home_month_picker_test.dart`, `integration_test/home_test.dart`.
- Symboles attendus (à créer) : `lib/domain/dashboard/period.dart` (`PeriodUnit {day, week, month, year}`, `Period(unit, start)`, `Period.containing(unit, date)`, `contains`, `next`, `previous`, `label(String locale)`, égalité par valeur, `budgetFor(Period, Money monthly)` arrondi au centime, `selectablePeriods(unit, today, {firstOperation})` du plus récent au plus ancien) ; `lib/application/dashboard/shown_period.dart` (`shownPeriodProvider`, `.notifier.select(Period)`, défaut = mois en cours, remplace `shownMonthProvider`) ; `MonthSummary.monthlyAverage` (`Money?`, non nul seulement pour l'année) ; `monthSummaryProvider` calculé sur la période. UI : `period.unit.*`, `period.item.*`, `period.today`, titres « Dépenses du jour / de la semaine / de l'année », « Moyenne par mois ».
- Lancer : `timeout 300 flutter test test/domain/dashboard/period_test.dart test/application/dashboard/shown_period_test.dart test/ui/screens/dashboard/home_period_test.dart test/ui/screens/dashboard/home_month_picker_test.dart test/ui/screens/operations/operations_period_test.dart` ; E2E : `just e2e-file period` (et `just e2e-file home` pour la clé renommée)
- En échec : 
  - `period_test.dart` (tout le fichier) — `Period`, `PeriodUnit`, `budgetFor`, `selectablePeriods` n'existent pas (erreur de compilation).
  - `shown_period_test.dart` (tout le fichier) — `shownPeriodProvider`, `Period`, `MonthSummary.monthlyAverage` n'existent pas.
  - `home_period_test.dart` : 7 tests en échec (feuille, semaine, jour, année, titre/dépensé/reste, revenir à aujourd'hui) — `period.unit.*` / `period.item.*` / `period.today` absents ; le test « le mois garde son titre » passe déjà (non-régression).
  - `operations_period_test.dart` — choisir la semaine : `period.unit.week` absent de la feuille.
  - `home_month_picker_test.dart` : 4 tests — `period.item.<yyyy-MM-01>` absent (l'ancienne clé est remplacée).
  - `integration_test/period_test.dart` — `period.unit.week` introuvable.
  - `integration_test/home_test.dart` (octobre) — `period.item.2026-10-01` introuvable.
- Notes : valeurs figées avec la base `seedDemoWithHistory` et un budget de 9 300,00 € sur le compte courant (`setAccountBudget`) : jour 310,00 €, semaine 23–29 nov. 2 170,00 €, année 111 600,00 €, dépensé 2026 = 12 802,57 €, moyenne 1 163,87 € (÷ 11).

## Green

- Fichiers : `lib/domain/dashboard/period.dart` (nouveau), `lib/domain/dashboard/month_summary.dart`, `lib/domain/operations/operations_list.dart`, `lib/application/dashboard/shown_period.dart` (nouveau, remplace `shown_month.dart`), `lib/application/dashboard/month_summary.dart`, `lib/ui/widgets/period_sheet.dart` (nouveau, remplace `month_picker.dart`), `lib/ui/screens/dashboard/{home_screen,month_card}.dart`, `lib/ui/screens/operations/operations_screen.dart`, `lib/ui/screens/stats/stats_screen.dart`, `lib/l10n/app_{fr,en}.arb` (+ généré)
- Changement : `Period`/`PeriodUnit`, `budgetFor` (jour par jour, arrondi au centime) et `selectablePeriods` en domaine pur ; `summarizeMonth` calcule sur une période (prévision seulement pour le mois en cours, `isCurrent`, `monthlyAverage` pour l'année) ; `shownPeriodProvider` remplace `shownMonthProvider`. Feuille `PeriodSheet` (segments, liste, « Revenir à aujourd'hui ») utilisée par l'accueil et Opérations (`OperationsFilter` filtre sur une période) ; le bouton garde `Key('home.month')`. Textes selon l'unité, tuiles reste / par jour (moyenne par mois pour l'année, reste seul pour le jour).
- Suite : 833 réussis, 0 échoué (baseline 802 réussis) ; E2E `period` et `home` verts ; lint propre.
- Questions ouvertes : aucune

## Review

- Verdict : fix first
- Must fix : lib/domain/dashboard/month_summary.dart (daysLeft, cas semaine) — `shown.end.difference(day).inDays` est faux au passage à l'heure d'été (24-29 mars : 2 au lieu de 3 jours, vérifié avec TZ=Europe/Paris), donc « par jour » de la semaine est faussé — compter en jours calendaires (`DateTime.utc(end.y,m,d).difference(DateTime.utc(day.y,m,d)).inDays`) et ajouter un test sur une semaine de changement d'heure.
- Consider :
  - lib/domain/operations/operations_list.dart — `month ?? DateTime(2000)` : défaut arbitraire, paramètre `month` hérité ; migrer les appelants vers `period` et le retirer.
  - lib/ui/screens/stats/stats_screen.dart:34 — `shownPeriodProvider.start` : une année ou une semaine donne janvier / le mois du lundi ; à décider (ticket silencieux).
  - lib/domain/dashboard/period.dart — tables de mois fr/en en dur dans le domaine (`intl` est permis) ; `selectablePeriodsProvider` (min des dates) sans test d'application.
- Points jugés OK : budgetFor (1×/30 + 6×/31, arrondi au centime, tests littéraux), moyenne ÷ mois courant inclus (11), prévision seulement pour le mois en cours, clé home.month conservée. Rien d'affaibli dans les tests modifiés ; l'ancien test de sélection d'un jour dans un mois n'a plus d'objet. Tests ciblés : 47 verts.

## Answer

- Domaine pur (`lib/domain/dashboard/period.dart`) : `Period` / `PeriodUnit`, `contains`, `next` / `previous`, libellés fr / en (« 23–29 nov. »), `budgetFor` calculé jour par jour (semaine à cheval : 1 × budget / 30 + 6 × budget / 31), `selectablePeriods` sans période future.
- `shownPeriodProvider` remplace `shownMonthProvider` (défaut : mois en cours). `summarizeMonth` calcule sur la période : prévision seulement pour le mois en cours, `monthlyAverage` pour l'année (dépensé ÷ mois écoulés, mois en cours compris).
- Feuille `PeriodSheet` (`lib/ui/widgets/period_sheet.dart`) : segments `period.unit.*`, liste `period.item.<yyyy-MM-dd>`, `period.today` ; ouverte par `home.month` (clé gardée) et sur Opérations, dont le filtre porte sur la période. Textes de l'accueil selon l'unité.
- Correction de review : jours restants de la semaine comptés en jours calendaires (UTC), juste au passage à l'heure d'été.
- Tests existants : clé `home.monthPicker.<yyyy-MM>` renommée `period.item.<yyyy-MM-01>` ; `shown_month_test.dart` remplacé par `shown_period_test.dart`.
- Vérifié : 833 tests verts (baseline 802), `just lint` propre, suite E2E complète 37 / 37.
