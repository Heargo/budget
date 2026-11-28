# Habitudes annuelles : détection resserrée, sans double comptage

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md`

## À faire

- Domaine (`lib/domain/forecast/`) : fonction pure `classifySpending(history, scheduled, habitStates, today)` → pour chaque dépense passée `scheduled` | `habit` | `variable` (spec), et `detectAnnualHabits` resserrée : groupes réguliers (≥ 6 des 12 derniers mois) exclus, moyenne ≥ 30 €, dépenses `scheduled` ignorées.
- `lib/application/forecast.dart` et `lib/application/stats.dart` : moyenne journalière et coefficients saisonniers calculés sur les seules dépenses `variable` ; habitudes et échéances inchangées. Une habitude désactivée retombe en `variable`.
- Onglet Saison (`lib/ui/screens/stats/season_tab.dart`) : habitudes triées par montant décroissant, visibles si ≥ 50 €, les autres repliées sous « N autres habitudes » (dépliable, `Key('stats.season.moreHabits')`), interrupteurs conservés. Libellés dans les deux ARB.
- Amender `docs/adr/0006-previsions-deterministes.md`.
- Recalculer les chiffres de démo attendus par les tests existants (prévision du mois, solde prévu, coefficients, Saison) et les justifier dans `## Answer`.

## Critères d'acceptation

- [ ] Une catégorie présente chaque mois (Courses) ne produit aucune habitude, même avec 3 ans d'historique.
- [ ] Cadeaux de Noël (~420 € fin décembre, 2 ans) reste une habitude ; une dépense annuelle de 12 € ne l'est pas.
- [ ] Une dépense d'habitude des 3 derniers mois n'entre pas dans la moyenne journalière ; une habitude désactivée y entre.
- [ ] Le coefficient de décembre n'inclut plus les cadeaux de Noël détectés comme habitude.
- [ ] Une opération importée au même montant qu'un paiement programmé, à ±3 jours d'une de ses occurrences et sur le même compte, n'entre ni dans la moyenne ni dans une habitude (loyer, abonnement annuel).
- [ ] Sur la démo, la prévision du mois = dépensé + variable + échéances + habitudes, sans aucune dépense comptée deux fois (test qui somme les parts et vérifie la classification de chaque opération).
- [ ] Saison : seules les habitudes ≥ 50 € sont visibles, triées par montant ; « N autres habitudes » déplie les autres ; une habitude repliée et activée compte toujours dans la prévision.
- [ ] E2E : l'onglet Saison montre les grosses habitudes de la démo et la ligne repliée.

## Baseline

`just test-summary` : All tests passed (540).

## Seams

- **Fonctions pures de `lib/domain/forecast/`** : `classifySpending(...)` et `detectAnnualHabits(...)` resserrée, testées directement (Dart pur, `today` en paramètre) : groupes réguliers exclus, seuil de 30 €, dépenses rattachées à un paiement programmé (par id, ou par occurrence : compte, montant à 1 € près, ±3 j, libellé proche ou même catégorie) classées `scheduled`, habitude désactivée → `variable`, chaque dépense dans une seule classe. Attrape les règles de classement ; rate leur usage par la prévision.
- **Providers de `lib/application/forecast.dart` / `stats.dart`** dans un `ProviderContainer` (Drift en mémoire `DemoData` avec historique, `Clock` fixe) : moyenne journalière et coefficients calculés sur les seules dépenses `variable` ; prévision du mois = dépensé + variable + échéances + habitudes, sans double compte (somme des parts, classification de chaque opération) ; une opération importée au montant d'un paiement programmé n'entre plus dans la moyenne. Les tests P01 / P02 / P03 / T03 qui affirment les anciens chiffres sont recalculés. Attrape un branchement oublié ; rate l'UI.
- **Onglet Saison en test widget** (`pumpApp`) + **E2E** `integration_test/stats_season_test.dart` : habitudes ≥ 50 € visibles, triées par montant, « N autres habitudes » (`Key('stats.season.moreHabits')`) déplie les autres avec leurs interrupteurs. Montants : espaces `intl` (U+202F, U+00A0).

## Red

- Fichiers de test :
  - `test/domain/forecast/spending_classification_test.dart` (nouveau)
  - `test/application/no_double_count_test.dart` (nouveau)
  - `test/helpers/habit_fixtures.dart` (nouveau : `addSmallHabits(db, {november})` ajoute des petites habitudes de test sur `seedDemoWithHistory`)
  - `test/application/season_test.dart`, `test/application/annual_habits_test.dart` (chiffres recalculés)
  - `test/ui/screens/stats/season_test.dart` (chiffres recalculés + tri, repli, EN)
  - `integration_test/stats_season_test.dart` (E2E ajouté, écrit mais non lancé)
- Lancer : `timeout 150 flutter test <fichier>` pour chacun des cinq fichiers `test/` ; E2E : `just e2e-file stats_season_test`
- En échec : 10 tests (+ 2 fichiers qui ne compilent pas encore, symboles manquants), le reste de la suite passe (537)
  - `spending_classification_test.dart` (tout le fichier) — ne compile pas : `lib/domain/forecast/spending_classification.dart`, `SpendingClass`, `classifySpending` et le paramètre `scheduled:` de `detectAnnualHabits` n'existent pas
  - `no_double_count_test.dart` (tout le fichier) — ne compile pas : `spendingClassesProvider` n'existe pas
  - `season_test` (application) coefficients — la saison compte encore les habitudes et le Loyer (ancien 1,0016…)
  - `season_test` (application) Black Friday désactivé — prévision 232141 au lieu de 232088 (avant) puis 221298 (après)
  - `annual_habits_test` Black Friday désactivé — même écart de chiffres
  - `season_test` (UI) « disabling Black Friday lowers the home forecast » — accueil à 2 321,41 € au lieu de 2 320,88 €
  - `season_test` (UI) tri par montant — l'ordre actuel est par fenêtre de mois
  - `season_test` (UI) repli « 2 autres habitudes » — pas de ligne `stats.season.moreHabits`, « Fleurs maman » visible
  - `season_test` (UI) libellé EN « 2 other habits » — absent
  - `season_test` (UI) habitude repliée comptée dans l'accueil — 2 360,88 € absent
  - E2E `stats_season_test` — non lancé (même cause que les tests UI)
  - Note : « without a small habit there is no folded row » (UI) passe déjà : garde-fou, pas un rouge.

### API publiques attendues (à créer par le green)

- `lib/domain/forecast/spending_classification.dart` :
  - `enum SpendingClass { scheduled, habit, variable }`
  - `Map<String, SpendingClass> classifySpending(List<Transaction> history, List<ScheduledPayment> scheduled, Set<String> disabledHabits, DateTime today)` : clé = `Transaction.id`, seules les dépenses passées (montant < 0, sans `transferId`, date ≤ today) y figurent. Écart avec le ticket (`habitStates`) : `AnnualHabitState` vit dans `application/`, le domaine reçoit donc l'ensemble des clés d'habitudes désactivées (`AnnualHabit.key`).
- `detectAnnualHabits(history, today, {List<ScheduledPayment> scheduled = const []})` (`annual_habits.dart`) : groupe régulier (dépenses dans ≥ 6 des 12 mois précédents) exclu, moyenne ≥ 30 € (3000 centimes inclus, 2999 exclu), dépenses `scheduled` ignorées. Les clés (`cat:<id>@<mois>`, `label:<libellé normalisé>@<mois>`) ne changent pas.
- `lib/application/forecast.dart` : `final spendingClassesProvider = FutureProvider<Map<String, SpendingClass>>(...)` (historique complet, habitudes désactivées lues du dépôt).
- Saison (UI) : lignes triées par montant décroissant ; `Key('stats.season.moreHabits')` avec le texte fr « N autres habitudes » / en « N other habits » (le test n'utilise que N = 2 et 3 ; singulier libre) ; les lignes repliées gardent leurs clés `stats.season.habit.<key>` et `.switch` une fois dépliées.
- Contrat `Season.coefficients` : calculé sur les seules dépenses `variable`, mois courant inclus (comme avant : `seasonalCoefficients(all)`) ; la prévision du mois, elle, n'utilise que les opérations avant le 1er du mois.

### Chiffres recalculés (script indépendant, il reproduit d'abord les anciens 232141 et 1,0016…)

Démo avec historique, aujourd'hui 2026-11-27. Aucun changement de `lib/data/demo/` n'est requis par mes tests : les 5 habitudes de la démo sont toutes ≥ 50 € (650, 420, 180, 120, 60), donc visibles ; les petites habitudes de l'E2E et des tests UI sont ajoutées par `addSmallHabits`.

- Moyenne journalière : inchangée, 332 000 / 92 j = 3 608,70 → `Money(3609)` (aucune habitude dans août-octobre 2026).
- Coefficient de novembre pour la prévision (avant le 1er nov.) : 1,2219 → 0,9616 ; partie variable 10 464 → 10 411.
- Prévision du mois (tous comptes) : 204 257 + 10 411 + 5 420 + 12 000 = **232 088** (était 232 141). Habitudes, échéances, dépensé inchangés.
- Black Friday désactivé : 221 298 (était 220 141) ; coefficient 1,0734, partie variable 11 621. L'écart n'est plus 12 000 mais 10 790.
- Accueil : 2 320,88 € (était 2 321,41 €), puis 2 212,98 € (était 2 201,41 €) ; avec `Chocolats` (+ 40 €, repliée) 2 360,88 €, puis désactivée 2 324,94 €.
- Coefficients Saison (janv. à déc.) : 0,9858 · 0,7246 · 0,9403 · 0,9601 · 0,9700 · 1,0096 · 1,2076 · 1,2670 · 1,0690 · 0,9502 · 0,9958 · 0,8797 (avant : 1,0016 · 1,0553 · 0,8496 · 0,8675 · 0,8764 · 0,9122 · 1,0911 · 1,1447 · 0,9658 · 0,8585 · 1,2294 · 1,2219). Détail des totaux mensuels variables dans le commentaire de `test/application/season_test.dart`.
- Classification de la démo : 159 dépenses = 10 `habit` + 1 `scheduled` (Loyer `tx-02`, occurrence prolongée en arrière de `sp-04`) + 148 `variable`.
- Tests inchangés : `evolution_test`, `home_month_picker_test`, `shown_month_test`, `home_test` (E2E), `trend` : ils n'affirment que le dépensé, les ratios vs moyenne ou aucun chiffre de prévision. Les tests sans historique (démo seule) restent à leurs chiffres : moyenne 0, coefficients 1.

### À décider

- **Coefficient de novembre dans l'onglet Saison (0,9958)** : calculé comme le code actuel, sur tout l'historique y compris novembre 2026 en cours (partiel). Il dépend de la classification du Loyer de novembre (`tx-02`) en `scheduled` : si le Loyer comptait, le coefficient serait 1,2261. Si le green préfère exclure le mois courant (comme la prévision), la valeur serait 0,9616 : à trancher avant le green.
- **« libellé proche »** : mon test `a close label is enough without a category` attend que « PRLV LOYER » corresponde à « Loyer » (l'un contient l'autre, après normalisation). Si la règle voulue est plus étroite, ajuster ce test.
- Les valeurs de `history.dart` n'ont pas besoin de changer pour ces tests.

## Décisions de l'orchestrateur (avant green)

- Coefficient de novembre : on garde le comportement actuel (mois courant inclus dans la saisonnalité, hors périmètre du ticket) et le Loyer `tx-02` est `scheduled` (occurrence d'un paiement programmé) → 0,9958.
- « PRLV LOYER » ↔ « Loyer » est un libellé proche : même normalisation que le rapprochement (préfixes `CB` / `PRLV SEPA` / `VIR SEPA` retirés, majuscules, sans accents).

## Green

- Fichiers : `lib/domain/forecast/{spending_classification,scheduled_match,annual_habits,month_forecast}.dart`, `lib/domain/recurrence/recurrence.dart`, `lib/application/{forecast,stats}.dart`, `lib/ui/screens/stats/season_tab.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés), `docs/adr/0006-previsions-deterministes.md`
- Changement : `classifySpending` (scheduled / habit / variable) avec un prédicat d'occurrence programmée partagé (`isScheduledOccurrence`, libellé via `normalizeLabel` du rapprochement, récurrence prolongée en arrière sauf `count`) ; `detectAnnualHabits` resserrée (groupes réguliers ≥ 6/12 mois exclus, ≥ 30 €, `scheduled:`) ; `spendingClassesProvider`, moyenne journalière (`variableIds` de `forecastMonth`) et coefficients sur les seules dépenses `variable` ; Saison triée par montant, ≥ 50 € visibles, ligne repliable `stats.season.moreHabits` (ARB pluriel fr/en) ; ADR 0006 amendé.
- Suite : 574 réussis, 0 échoué (baseline 540 + nouveaux tests) ; lint propre.
- Questions ouvertes : aucune (E2E non lancé, comme demandé).

## Answer

Classification unique des dépenses passées, `classifySpending` (`lib/domain/forecast/spending_classification.dart`) : `scheduled` (porte un `scheduledPaymentId`, ou tombe sur une occurrence d'un paiement programmé : même compte, montant à 1 € près, ±3 j, libellé proche via `normalizeLabel` du rapprochement ou même catégorie ; récurrence prolongée en arrière, `scheduled_match.dart`), `habit`, `variable`. `detectAnnualHabits` resserrée : un groupe présent dans au moins 6 des 12 derniers mois, prélèvements programmés compris, ne produit aucune habitude ; moyenne d'au moins 30 € ; les dépenses `scheduled` sont hors des occurrences. Moyenne journalière et coefficients saisonniers calculés sur les seules dépenses `variable` (`lib/application/forecast.dart`, `stats.dart`, `spendingClassesProvider`) ; une habitude désactivée redevient `variable`. Saison : habitudes triées par montant, visibles si ≥ 50 €, les autres sous « N autres habitudes » (`stats.season.moreHabits`). ADR 0006 amendé.

Chiffres de démo recalculés par un script indépendant (qui reproduit d'abord les anciennes valeurs 232 141 et 1,0016) : prévision du mois 2 321,41 € → 2 320,88 € (le loyer `tx-02` est désormais `scheduled` et sort de la moyenne et de la saisonnalité) ; Black Friday désactivé 2 201,41 € → 2 212,98 € (la dépense redevient variable et compte dans la moyenne et le coefficient) ; coefficients Saison 0,9858 · 0,7246 · 0,9403 · 0,9601 · 0,9700 · 1,0096 · 1,2076 · 1,2670 · 1,0690 · 0,9502 · 0,9958 · 0,8797 (décembre, sans les cadeaux de Noël, passe sous 1) ; moyenne journalière inchangée à 3 609 centimes. Le mois courant reste inclus dans la saisonnalité, comme avant.

Vérifié : `just test-summary` 574 verts, lint propre, `just e2e-summary` 27 verts (l'ancien E2E Black Friday défile désormais jusqu'à l'interrupteur, la liste étant triée par montant). Hors dépôt, sur le vrai historique de l'utilisateur : 8 habitudes, dont 6 ≥ 50 € ; plus de régularisations EDF ni d'assurances.
