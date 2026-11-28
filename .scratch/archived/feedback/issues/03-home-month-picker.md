# Accueil : choisir le mois affiché

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Date de l'accueil)

## À faire

- `_MonthButton` de l'accueil devient un bouton (`Semantics` bouton, 48 dp) qui ouvre un sélecteur de mois : les mois qui ont des opérations, jusqu'au mois en cours, le plus récent en haut.
- Un provider de mois affiché (défaut : mois du `Clock`), lu par `monthSummaryProvider` : total, catégories et opérations du mois choisi.
- Mois passé : réel seul, sans prévision ni « reste à dépenser » ; le libellé du bouton affiche ce mois. Mois en cours : affichage actuel inchangé.
- Retour au mois en cours : choisir ce mois dans le sélecteur ; et à chaque relance de l'app.

## Critères d'acceptation

- [ ] Toucher le mois ouvre le sélecteur.
- [ ] Sur la démo, choisir octobre affiche le total d'octobre et ses opérations, sans prévision.
- [ ] Revenir au mois en cours rend la prévision.
- [ ] Le filtre de compte s'applique aussi au mois choisi.
- [ ] E2E : ouvrir le mois précédent depuis l'accueil.

## Baseline

`just test-summary` : All tests passed (442).

## Seams

- **Provider de `lib/application/dashboard/`** dans un `ProviderContainer` (Drift en mémoire `DemoData`, `Clock` fixe) : un provider public du mois affiché (défaut : mois du `Clock`, sélectionnable) ; `monthSummaryProvider(filter)` donne, pour octobre, le total réel d'octobre et ses opérations, sans prévision ; pour le mois en cours, le résumé actuel ; la liste des mois sélectionnables (mois qui ont des opérations, jusqu'au mois en cours, le plus récent d'abord). Attrape un mois ignoré ou une prévision affichée sur un mois passé ; rate l'UI.
- **Accueil en test widget** (`pumpApp`, `DemoData`) : le bouton mois est un bouton sémantique 48 dp qui ouvre le sélecteur ; choisir octobre affiche « Octobre 2026 », le total d'octobre, ses opérations, pas de prévision ni de reste ; revenir au mois en cours rend la prévision ; le filtre de compte s'applique au mois choisi. Montants : espaces `intl` (U+202F, U+00A0). Attrape le câblage ; rate le rendu sur téléphone.
- **E2E** `integration_test/home_test.dart` : ouvrir le mois précédent depuis l'accueil.

## Red

- Fichiers de test : `test/application/dashboard/shown_month_test.dart`, `test/ui/screens/dashboard/home_month_picker_test.dart`, `integration_test/home_test.dart` (nouveau test, non lancé)
- Lancer : `timeout 150 flutter test test/application/dashboard/shown_month_test.dart test/ui/screens/dashboard/home_month_picker_test.dart` ; E2E : `just e2e-file home_test`
- Données : `DemoData.seed` n'a aucune opération en octobre. Les tests utilisent `seedDemoWithHistory` : octobre 2026 = 4 dépenses sans catégorie de 240,00 € (jours 4, 11, 18, 25, compte courant, libellés `Dépenses 2026-10 #0..#3`), total 960,00 €, Joint = 0.
- API attendue par les tests (pour le green) :
  - `lib/application/dashboard/shown_month.dart` (importé directement par le test) :
    - `final shownMonthProvider = NotifierProvider<ShownMonthNotifier, DateTime>(ShownMonthNotifier.new)` ; l'état est le 1er du mois (`DateTime(y, m)`), défaut = mois du `clockProvider` ; `void select(DateTime month)` normalise au 1er du mois (`select(DateTime(2026,10,17))` donne `DateTime(2026,10)`).
    - `final selectableMonthsProvider = FutureProvider<List<DateTime>>` : 1ers de mois ayant au moins une opération, jusqu'au mois du Clock inclus (pas de mois futur), le plus récent d'abord.
  - `MonthSummary.hasForecast` (`bool`) : `false` pour un mois passé (et alors `upcoming` vide, `recent` = les opérations de ce mois, plus récentes d'abord, filtre de compte appliqué) ; `true` pour le mois en cours. `monthSummaryProvider(filter)` lit `shownMonthProvider`.
  - Clés UI : bouton mois `Key('home.month')` (Semantics bouton, hauteur et largeur >= 48) ; ligne du sélecteur `Key('home.monthPicker.<yyyy-MM>')` (ex. `home.monthPicker.2026-10`). Libellé du bouton « Octobre 2026 » / « Novembre 2026 ». Un mois passé n'affiche ni « Prévision fin de mois », ni « Reste à dépenser », ni « Soit par jour ».
- En échec : 12 tests
  - shown_month_test.dart (7) : tout le fichier échoue à la compilation — `shown_month.dart`, `shownMonthProvider`, `selectableMonthsProvider`, `MonthSummary.hasForecast` n'existent pas (défaut Clock, mois courant avec prévision, octobre sans prévision, sélection d'un jour, filtre de compte, retour au mois courant, mois sélectionnables).
  - home_month_picker_test.dart (5) : `Key('home.month')` introuvable (bouton sémantique 48 dp, ouverture du sélecteur, octobre sans prévision, retour au mois courant, filtre de compte sur le mois choisi).
  - integration_test/home_test.dart (1, non lancé) : ouvrir le mois précédent depuis l'accueil — échouera sur `Key('home.month')` introuvable.

## Green

- Fichiers : `lib/application/dashboard/shown_month.dart` (nouveau), `lib/application/dashboard/month_summary.dart`, `lib/domain/dashboard/month_summary.dart`, `lib/ui/screens/dashboard/home_screen.dart`, `lib/ui/screens/dashboard/month_card.dart`
- Changement : `shownMonthProvider` (défaut mois du Clock, `select` normalise au 1er) et `selectableMonthsProvider` ; `summarizeMonth` prend `month` et, pour un mois passé, renvoie `hasForecast: false`, `upcoming` vide, `recent` limité au mois ; `monthSummaryProvider` lit le mois affiché. `_MonthButton` devient un bouton sémantique (`home.month`, 48 dp) qui ouvre une feuille de mois (`home.monthPicker.<yyyy-MM>`) ; `MonthCard` masque prévision, reste et par jour hors mois en cours. Aucune chaîne nouvelle.
- Suite : 451 réussis, 3 échoués (baseline 442 tous verts) ; les 3 échecs sont dans `home_month_picker_test.dart` (octobre, retour au mois courant, filtre de compte). Les 9 autres tests du ticket passent.
- Questions ouvertes : les littéraux `_spentOctober` et `_spentNovember` de `home_month_picker_test.dart` contiennent des espaces ASCII (0x20), alors que `Money.format` produit U+202F et U+00A0 (comme `spentAll` de `edit_transaction_test.dart`) : test à corriger côté red, je n'y touche pas. `just lint` signale aussi un import inutile `account_filter.dart` dans `shown_month_test.dart` (test indexé, non modifiable) ; le lint de `lib` est propre. E2E non lancé.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/domain/dashboard/month_summary.dart:~170 — obsession des primitives : pour un mois passé, `forecast`, `remaining` et `perDay` portent des valeurs factices (spent, 0) à côté de `hasForecast: false`, et `isCurrent ? forecast.total : Money(spent)` est dupliqué — type optionnel (`MonthForecastView?`) ou variable locale.
  - lib/application/dashboard/shown_month.dart:~27 — `selectableMonthsProvider` inclut toujours le mois en cours même sans opération (utile pour revenir) ; l'écrire dans le doc-comment.
  - lib/ui/screens/dashboard/home_screen.dart:~150 — `_pickMonth` lit `selectableMonthsProvider.future` à l'ouverture : la liste ne se met pas à jour si une opération arrive pendant que la feuille est ouverte (négligeable).

## Answer

`lib/application/dashboard/shown_month.dart` : `shownMonthProvider` (mois affiché, défaut mois du `Clock`, `select` ramène au 1er) et `selectableMonthsProvider` (mois qui ont des opérations, jusqu'au mois en cours inclus, le plus récent d'abord). `summarizeMonth` prend le mois : pour un mois passé, `hasForecast: false`, pas d'échéances à venir, opérations de ce mois seulement. Accueil : le bouton mois (`Key('home.month')`, bouton sémantique 48 dp) ouvre une feuille de mois (`home.monthPicker.<yyyy-MM>`) ; `MonthCard` masque prévision, reste et « par jour » hors mois en cours ; le filtre de compte s'applique au mois choisi. Le mois en cours revient à chaque relance (état en mémoire). Tests rouges corrigés à l'orchestration (espaces `intl` des montants, import inutilisé). Vérifié : 12 tests (7 application, 5 widget), `just test-summary` 454 verts, lint propre, `just e2e-summary` 25 verts (dont ouvrir le mois précédent).
