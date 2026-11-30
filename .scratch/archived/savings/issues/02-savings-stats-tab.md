# Statistiques : onglet Épargne (tous les comptes ou comptes d'épargne, par mois ou par année)

Status: resolved
Type: task
Blocked by: W01, C05
UI: oui

Spec : `../spec.md` (Onglet Épargne). Maquette : Statistiques › Épargne.

## À faire

- Domaine : `savingsByPeriod` (spec) dans `lib/domain/stats/`, Dart pur, `today` en paramètre.
- Provider de l'onglet (mode, unité, sélection en mémoire de l'écran) ; le filtre de comptes partagé n'est ni lu ni modifié.
- Onglet « Épargne » : la ligne de pastilles de comptes devient « Tous les comptes » / « Comptes d'épargne » (pas d'autre sélecteur), carte du graphique (titre, plage, Par mois / Par année, barres autour de zéro, sélection, encadré de détail, légende `ChartLegend`, ligne d'explication), trois tuiles, carte « Comment c'est calculé ? », carte « Aucun compte d'épargne ».
- Libellés fr / en ; `Semantics` : chaque barre est un bouton annoncé « mars 2026 : +520 € ».

## Critères d'acceptation

- [x] Tous les comptes, par mois (historique synthétique) : revenus 2 650 €, dépenses 2 130 €, virement de 300 € vers le livret ⇒ +520 € (le virement ne compte pas) ; un mois à dépenses > revenus ⇒ barre négative.
- [x] Sur l'onglet Épargne, deux pastilles seulement ; revenir à Évolution retrouve la ligne de comptes et le filtre d'avant.
- [x] Comptes d'épargne : versement 300 €, retrait 600 €, intérêts 142 € ⇒ −158 € ; un compte d'un autre type n'y entre pas.
- [x] Par année : une barre par année de l'historique, année en cours hachurée ; total et moyenne par an justes.
- [x] Taux d'épargne = total des économies / total des revenus de la plage (arrondi à l'unité).
- [x] Toucher une barre : détail de cette période ; défaut : période en cours.
- [x] Aucun compte d'épargne : carte « Aucun compte d'épargne », « Ouvrir Comptes » mène à Comptes.
- [x] E2E : Statistiques › Épargne › Comptes d'épargne › Par année : les barres et le détail s'affichent.

## Baseline

`flutter test` : ~1286 tests verts (après W01), plus les instables connus.

## Seams

- **`savingsByPeriod` (`lib/domain/stats/`, Dart pur, `today` en paramètre)** sur un historique synthétique : attrape tous comptes (revenus − dépenses, virements internes exclus, négatif possible), comptes d'épargne (versements, retraits, intérêts, comptes d'un autre type exclus), par mois (12 derniers) et par année, période en cours, totaux, moyenne, taux ; rate l'UI.
- **Onglet Épargne en test widget** (`pumpApp`, `DemoData` + historique synthétique) par l'onglet « Épargne » (3e), les pastilles « Tous les comptes » / « Comptes d'épargne » (`stats.savings.mode.<all|savings>`), l'unité (`stats.savings.unit.<month|year>`), les barres (`stats.savings.bar.<i>`, `Semantics` bouton), le détail (`stats.savings.detail`), les tuiles, la carte « Aucun compte d'épargne » : attrape le remplacement de la ligne de comptes sur cet onglet seulement (filtre des autres onglets intact), la sélection d'une barre, le détail ; rate le rendu exact.
- **E2E `integration_test/stats_test.dart`** (complété) : Statistiques › Épargne › Comptes d'épargne › Par année.

## Red

- Fichiers de test : `test/helpers/savings_fixtures.dart` (historique synthétique, comptes `acc-current` / `acc-joint` / `acc-savings`, `seedSavingsHistory(db, withSavings:)`), `test/domain/stats/savings_test.dart`, `test/ui/screens/stats/savings_test.dart`, `integration_test/stats_test.dart` (E2E ajouté).
- Lancer : `flutter test test/domain/stats/savings_test.dart test/ui/screens/stats/savings_test.dart` et `just e2e-file stats`
- Contrat public :
  - `lib/domain/stats/savings.dart` : `enum SavingsMode { all, savings }`, `enum SavingsUnit { month, year }`, `SavingsPeriod { DateTime start; Money income, expenses, deposits, withdrawals, interest, value; bool isCurrent }` (magnitudes ≥ 0, `value` signé ; `income`/`expenses` toujours tous comptes, virements exclus, intérêts = revenu), `List<SavingsPeriod> savingsByPeriod(List<Transaction>, List<Account>, SavingsMode, SavingsUnit, DateTime today)` (positionnels, plus ancien d'abord ; mois : 12 derniers, vides inclus ; année : de la première année de l'historique à l'année en cours), `SavingsTotals { Money total, average; int? rate }` et `savingsTotals(List<SavingsPeriod>)` (rate = round(total / Σ income × 100), null sans revenu).
  - `StatsTab { evolution, categories, savings, season, trend }` (savings = 3e). Provider de l'onglet (mode, unité, sélection) : libre, non testé directement ; changer de mode ou d'unité remet la sélection sur la période en cours.
  - Clés : `stats.savings.mode.all|savings`, `stats.savings.unit.month|year`, `stats.savings.bar.<i>` (plus ancien d'abord, `Semantics` bouton, libellé « mars 2026 : +520 € », « décembre 2025 : −198 € », « 2026 : 0 € » ; en : « March 2026: +€520 »), `stats.savings.detail` (un `Text` par titre, libellé et valeur ; zéro = « 0 € » sans signe), `stats.savings.tile.total|average|rate` (libellé puis valeur), `stats.savings.sub`, `stats.savings.explain`, `stats.savings.empty`, `stats.savings.openAccounts`, légende `chart.legend`. Les clés `stats.accountChip.*` sont absentes sur l'onglet.
  - Textes fr : « Épargne », « Tous les comptes », « Comptes d'épargne », « Par mois », « Par année », « Économies : revenus − dépenses » (U+2212), « Versé sur l'épargne », « déc. 2025 → nov. 2026 », « 2024 → 2026 », « Tous les comptes · virements entre vos comptes exclus », détails « Novembre 2026 · en cours » / « 2026 · jusqu'à fin nov. » avec Revenus / Dépenses / Économies ou Versements / Retraits / Intérêts / Variation, tuiles « Total 12 mois » / « Total depuis 2024 », « Moyenne par mois » / « Moyenne par an », « Taux d'épargne » / « Part des revenus », légende « Mis de côté », « Dépensé plus que gagné » / « Retiré », « En cours », « Comment c'est calculé ? », « Aucun compte d'épargne », « Ouvrir Comptes ».
  - Textes en : « Savings », « All accounts », « Savings accounts », « By month », « By year », « Savings: income − expenses », « Total 12 months », « Average per month », « Savings rate », « Set aside », « Spent more than earned », « In progress », « How is this calculated? », « No savings account », « Open Accounts ».
- Tests existants à revoir (4 → 5 onglets) : `test/ui/screens/stats/stats_conformity_test.dart:162` (boucle « the four chips are under the tabs » sur Évolution, Catégories, Saison, Tendance : reste vraie, ne pas y ajouter Épargne) ; aucun autre test ne compte les onglets.
- En échec : 48 tests
  - `test/domain/stats/savings_test.dart` : fichier entier (20 tests) — `lib/domain/stats/savings.dart` n'existe pas (erreur de compilation : `savingsByPeriod`, `SavingsMode`, `SavingsUnit`, `savingsTotals`).
  - `test/ui/screens/stats/savings_test.dart` : 27 tests — aucun onglet « Épargne » / « Savings » dans les Statistiques (tap introuvable) ; couvrent pastilles, mois, comptes d'épargne, année, aucun compte, anglais.
  - `integration_test/stats_test.dart` : « Statistiques › Épargne › Comptes d'épargne › Par année » — onglet « Épargne » introuvable (les 2 autres tests du fichier passent).

## Green

- Fichiers : `lib/domain/stats/savings.dart`, `lib/application/savings.dart`, `lib/application/navigation.dart` (StatsTab.savings), `lib/ui/screens/stats/savings_tab.dart`, `lib/ui/screens/stats/stats_screen.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n générés)
- Changement : `savingsByPeriod` / `savingsTotals` en Dart pur ; provider `savingsViewProvider` (mode, unité, sélection) et `savingsDataProvider` ; onglet Épargne (barres autour de zéro, période en cours hachurée, détail, légende `ChartLegend`, tuiles, carte d'explication, carte « Aucun compte d'épargne ») ; deux pastilles de mode à la place de la ligne de comptes sur cet onglet seulement.
- Suite : 1328 réussis / 3 échoués (les 3 tests de `test/ui/screens/stats/savings_test.dart` qui utilisent `addTearDown(handle.dispose)`, voir ci-dessous) ; lint propre ; E2E `stats` 3/3.
- Questions ouvertes : les tests lignes 214, 416 et 486 de `test/ui/screens/stats/savings_test.dart` échouent seulement sur « A SemanticsHandle was active at the end of the test » (toutes les assertions passent) : `addTearDown` s'exécute après la vérification des handles ; les autres tests du dépôt appellent `handle.dispose()` en fin de test. À corriger dans le test.

## Review

- Verdict : ship
- Must fix : aucun
- Consider : lib/domain/stats/savings.dart:74-80 — la branche « virement entre deux comptes d'épargne ignoré » (savingsLegs) n'est couverte par aucun test ; ajouter un cas ou retirer la branche. lib/domain/stats/savings.dart:93-95 — une opération datée après aujourd'hui dans le mois en cours est comptée dans la période en cours ; acceptable, à confirmer. Spec « historique insuffisant (moins d'un mois complet) » : non demandé par le ticket, non implémenté.

## Answer

- Onglet « Épargne » des Statistiques, 3e (Évolution, Catégories, Épargne, Saison, Tendance). Sur cet onglet, la ligne de comptes est remplacée par « Tous les comptes » / « Comptes d'épargne » ; le filtre des autres onglets n'est pas touché.
- Calcul pur `savingsByPeriod` / `savingsTotals` (`lib/domain/stats/savings.dart`) : tous les comptes = revenus − dépenses, virements internes exclus ; comptes d'épargne (type Épargne) = versements − retraits + intérêts ; 12 derniers mois ou toutes les années ; période en cours ; total, moyenne, taux.
- Barres autour de zéro (période en cours hachurée, bouton sémantique « mars 2026 : +520 € »), détail de la période sélectionnée, légende, trois tuiles, explication, carte « Aucun compte d'épargne » avec « Ouvrir Comptes ».
- Test corrigé par l'orchestrateur : `handle.dispose()` en fin de test (3 tests).
- Vérifié : 47 tests W02 verts, `test/ui/screens/stats` 161 verts (review) ; suite complète (green) 1328 + ces 3 ; `just lint` propre ; `just e2e-file stats` vert.
