# Statistiques : écran et onglet Évolution

Status: resolved
Type: task
Blocked by: P02, D01
UI: oui

Spec: `../spec.md`

## Critères d'acceptation

- [x] Domaine : `cumulativeSeries(transactions, month, today)` donne 27 points dont le dernier = dépensé ; la projection relie (27, dépensé) à (30, prévision).
- [x] « vs moyenne 3 mois » et « vs novembre 2025 » affichent des pourcentages signés calculés depuis `DemoData`.
- [x] Les 7 barres des derniers jours correspondent aux dépenses du 21 au 27 nov.
- [x] Le filtre de compte choisi sur l'accueil est actif en arrivant.
- [x] E2E : Accueil → Statistiques → l'onglet Évolution montre « Cumul des dépenses ».

## Baseline

`just test-summary` (develop, après P03) : 244 passed, 0 failed. E2E : non exécutable sur cette machine (`ninja` absent).

## Seams

- **Fonctions pures de `lib/domain/stats/`** (`cumulativeSeries(transactions, month, today)` et les écarts « vs moyenne 3 mois » / « vs même mois N-1 », dépenses des 7 derniers jours ; `today` en paramètre) : attrape les 27 points, le dernier = dépensé, la projection (27, dépensé) → (30, prévision), les pourcentages signés, les 7 barres du 21 au 27 nov. ; rate l'UI.
- **Écran Statistiques, onglet Évolution** en test widget (`pumpApp` avec une base `seedDemoWithHistory` — la démo de base n'a pas d'historique —, `Clock` fixe au 27 nov.) : attrape la navigation Accueil → Statistiques, « Cumul des dépenses », les tuiles « vs moyenne 3 mois » / « vs novembre 2025 » avec leurs pourcentages, les 7 barres, le filtre de compte de l'accueil actif en arrivant ; rate le rendu exact des courbes.
- **E2E `integration_test/stats_evolution_test.dart`** : Accueil → Statistiques → « Cumul des dépenses ».

## Red

- Fichiers de test : `test/domain/stats/evolution_test.dart`, `test/ui/screens/stats/evolution_test.dart`, `integration_test/stats_evolution_test.dart`
- Lancer : `flutter test test/domain/stats/evolution_test.dart test/ui/screens/stats/evolution_test.dart` ; E2E : `xvfb-run -a flutter test integration_test/stats_evolution_test.dart -d linux` (non exécutable ici, `flutter analyze` propre)
- Contrat posé par les tests : `lib/domain/stats/cumulative_series.dart` (`cumulativeSeries(transactions, month, today, {forecast})` → `.actual` / `.projection`, points `{day, amount: Money}`), `spending_comparison.dart` (`vsThreeMonthAverage`, `vsSameMonthLastYear` : `int?` signé arrondi, comparés à nombre de jours égal jusqu'à `today`), `daily_spending.dart` (`lastDaysSpending(transactions, today)` → 7 `{date, amount}`) ; UI : clés `stats.vsAverage`, `stats.vsLastYear`, `stats.dayBar.<yyyy-MM-dd>` (Semantics label contenant le montant), onglet « Évolution ».
- En échec : 11 tests (7 domaine, 4 widget ; l'E2E non lancé)
  - cumulativeSeries : 27 points, le dernier = dépensé — symboles du domaine absents
  - cumulativeSeries : projection (27, dépensé) → (30, prévision) — idem
  - vs moyenne 3 mois (+50 %) — `vsThreeMonthAverage` absent
  - vs moyenne 3 mois (−20 %) — idem
  - vs même mois N-1 (+20 %) — `vsSameMonthLastYear` absent
  - sans référence : null — idem
  - lastDaysSpending : 7 barres du 21 au 27 nov. — `lastDaysSpending` absent
  - Accueil → Statistiques → Évolution « Cumul des dépenses » — l'onglet « Évolution » n'existe pas (écran placeholder)
  - tuiles +85 % / +118 % ; 7 barres ; filtre Courant actif (+57 % / +85 %) — même cause (3 tests UI)

## Green

- Fichiers : `lib/domain/stats/{spending,cumulative_series,spending_comparison,daily_spending}.dart`, `lib/application/stats.dart`, `lib/ui/screens/stats/{stats_screen,evolution_tab}.dart`, `lib/ui/shell.dart`, `lib/l10n/app_{fr,en}.arb`
- Changement : fonctions pures du domaine (cumul + projection, écarts vs moyenne 3 mois / même mois N-1 à jours égaux, 7 derniers jours) ; `evolutionProvider(filter)` qui réutilise `accountFilterProvider` et `monthForecastProvider` ; écran Statistiques avec l'onglet Évolution (courbe fl_chart, deux tuiles, 7 barres) remplaçant le placeholder.
- Suite : 255 réussis / 0 échoué (baseline 244) ; lint propre ; E2E non lancé.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/screens/stats/evolution_tab.dart:23-30 — le formatage du pourcentage signé (signe −, « – », « % ») est de la logique d'affichage en ligne, non testée en domaine ; extraire en fonction pure (`*_logic.dart`) et passer « – » par l'ARB.
  - lib/l10n/app_en.arb (statsDayBarLabel) — « {day} : {amount} » garde l'espace insécable à la française dans la version anglaise ; utiliser « {day}: {amount} ».
  - lib/ui/screens/stats/stats_screen.dart:10 — `ConsumerWidget` sans `ref` (StatelessWidget suffit) ; SegmentedToggle à un seul libellé et `onSelect` vide : généralité anticipée, acceptable tant que les onglets suivants arrivent.
  - lib/domain/stats/spending_comparison.dart:8-45 — `current` (dépensé jusqu'à today) calculé à l'identique dans les deux fonctions ; duplication mineure.
  - Critères du ticket non cochés et Status encore `claimed` (à faire à la clôture).

## Answer

- Domaine (`lib/domain/stats/`, pur) : `cumulativeSeries` (cumul réel jusqu'à `today` + projection jusqu'à la prévision de fin de mois), `vsThreeMonthAverage` / `vsSameMonthLastYear` (pourcentages signés à nombre de jours égal ; null sans référence), `lastDaysSpending` (7 derniers jours).
- Application : `evolutionProvider(filter)` sur `accountFilterProvider` et `monthForecastProvider` (le filtre de l'accueil est actif en arrivant).
- UI : l'écran Statistiques remplace le placeholder ; onglet Évolution avec « Cumul des dépenses » (courbe `fl_chart`), tuiles « vs moyenne 3 mois » / « vs novembre 2025 », « Dépenses par jour » (7 barres).
- Interprétation : écarts calculés à nombre de jours égal (jusqu'au 27) ; Black Friday 2025 (le 28) est donc hors de la référence N-1. Démo + historique : +85 % / +118 % (Tous).
- Orchestrateur : libellé EN des barres corrigé en « {day}: {amount} » (review).
- Vérifié : 255 passed (baseline 244), `just lint` propre, E2E `just e2e-file stats_evolution` passe (headless). Autres Consider de la review non traités.
