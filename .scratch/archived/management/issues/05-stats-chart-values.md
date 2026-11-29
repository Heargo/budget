# Statistiques : chiffres sur les graphiques

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Chiffres sur les graphiques)

## À faire

- Format commun : `Money.formatRounded(locale)` (ou équivalent dans `lib/domain/money.dart`) qui arrondit à l'euro, sans centimes, au demi supérieur (`1 239,50 €` → `1 240 €`). Graduations d'axe : fonction pure `niceTicks(max, count)` (domaine ou `lib/ui/widgets/`) qui donne des valeurs rondes (0, 500, 1 000…).
- **Évolution, cumul** (`evolution_tab.dart`, `fl_chart`) : axe gauche à 3 graduations (`niceTicks`), abscisse jours 1, 8, 15, 22, dernier jour ; étiquette du point « aujourd'hui » (`Key('stats.evolution.todayLabel')`, dépensé), de la fin de projection (`Key('stats.evolution.forecastLabel')`, prévu), de la ligne de budget (`Key('stats.evolution.budgetLabel')`). `lineTouchData` activé : infobulle « <jour> · <cumul> ».
- **Évolution, 7 derniers jours** : montant arrondi au-dessus de chaque barre (`Key('stats.dayBar.<date>.value')`, rien pour 0 €), « lun. 23 » dessous.
- **Catégories, donut** : au centre, total du mois (`Key('stats.categories.total')`) et « dépensé » ; `pieTouchData` activé : infobulle catégorie, montant, part.
- **Saison** : coefficient au-dessus de chaque barre (`Key('stats.season.bar.<m>.value')`, deux décimales, virgule en fr), gras pour le mois en cours et le suivant ; la légende indique que les pointillés valent 1,00.
- **Tendance** : total au-dessus de chaque barre (`Key('stats.trend.bar.<yyyy-MM>.value')`) ; mois en cours : réel puis « +<prévu> prévu ».
- Une étiquette qui chevauche sa voisine se masque ; `Semantics` gardent la valeur exacte.
- Libellés fr / en.

## Critères d'acceptation

- [ ] `formatRounded` : 123 456 c → « 1 235 € » (fr, espaces `intl`), « €1,235 » (en) ; 0 → « 0 € ».
- [ ] `niceTicks(1 840 €, 3)` donne 0, 1 000, 2 000 (ou une suite ronde équivalente documentée dans le test).
- [ ] Évolution (démo, 27/11) : l'étiquette du jour montre le dépensé du mois arrondi, celle de la projection la prévision arrondie, la ligne de budget son montant.
- [ ] Les 7 barres de jours ont leur montant, sauf les jours à 0 €.
- [ ] Le centre du donut affiche le total des dépenses du mois.
- [ ] Chaque barre de Saison montre son coefficient ; novembre et décembre en gras.
- [ ] Chaque mois de Tendance montre son total ; novembre montre aussi la part prévue.
- [ ] En anglais, les mêmes étiquettes suivent le format `en`.
- [ ] E2E : ouvrir Statistiques et lire le montant dépensé sur le graphique Évolution.

## Baseline

`just test-summary` : 693 tests, All tests passed!

## Seams

- **Fonctions pures** `Money.formatRounded(locale)` (`lib/domain/money.dart`) et `niceTicks(max, count)` : attrape l'arrondi à l'euro au demi supérieur, les formats fr / en, 0 €, des graduations rondes ; rate l'affichage.
- **Onglets Statistiques en test widget** (`pumpApp`, `DemoData`, horloge au 27/11) par les `Key` du ticket (`stats.evolution.todayLabel` / `forecastLabel` / `budgetLabel`, `stats.dayBar.<date>.value`, `stats.categories.total`, `stats.season.bar.<m>.value`, `stats.trend.bar.<yyyy-MM>.value`) et leurs textes, en fr et en : attrape la présence et la valeur arrondie des étiquettes, l'absence pour 0 €, le gras de Saison ; rate le chevauchement réel au pixel.
- **E2E `integration_test/`** : ouvrir Statistiques et lire le montant dépensé sur le graphique Évolution.

## Red

- Fichiers de test : `test/domain/money_rounded_test.dart`, `test/ui/screens/stats/chart_values_test.dart`, `integration_test/stats_chart_values_test.dart`
- Lancer : `flutter test test/domain/money_rounded_test.dart test/ui/screens/stats/chart_values_test.dart` ; `just e2e-file stats_chart_values`
- Contrat à respecter par le green : `Money.formatRounded(String locale)` dans `lib/domain/money.dart` ; `List<Money> niceTicks(Money max, int count)` dans `lib/domain/stats/nice_ticks.dart` ; chaque `Key` `….value` / `…Label` / `stats.categories.total` est posée sur le `Text` (ou un ancêtre) de l'étiquette ; `FlTitlesData.show` vrai avec axes gauche et bas ; Saison : gras = `FontWeight.w700` sur le `Text` de `stats.season.bar.<m>.value`, mois 11 et 12 seulement ; Tendance : un seul `Text` par barre, « 2 043 € · +278 € prévu » pour novembre ; Évolution : `Semantics` des étiquettes aujourd'hui / prévision avec le montant exact (« 2 042,57 € », « 2 320,88 € »). Valeurs figées vérifiées avec les providers sur `seedDemoWithHistory` au 27/11 (dépensé 204 257 c, prévu 232 088 c, budget 245 000 c, prévu restant 27 831 c).
- En échec : 2 tests domaine (compilation : `formatRounded` et `niceTicks` absents ; le fichier ne compile pas) et 18 tests widget + 1 E2E :
  - Évolution : étiquettes aujourd'hui / prévision / budget (fr) — clés absentes
  - Évolution : Semantics des étiquettes avec montant exact — clés absentes
  - Évolution : `lineTouchData.enabled` — désactivé
  - Évolution : axes gauche et bas — `titlesData.show` faux
  - Évolution en anglais : étiquettes `€2,043` / `€2,321` / `€2,450` — clés absentes
  - 7 jours : montants arrondis, rien pour 0 € — clés `.value` absentes
  - 7 jours : « lun. 23 » / « ven. 27 » — texte absent
  - 7 jours en anglais : `€13`, `€23` — clés absentes
  - Donut : total au centre et « dépensé » — clé / texte absents
  - Donut : `pieTouchData.enabled` — désactivé
  - Donut en anglais : `€2,043` — clé absente
  - Saison : coefficients à 2 décimales — clés absentes
  - Saison : gras en novembre et décembre seulement — clés absentes
  - Saison : légende « pointillés = 1,00 » — texte absent
  - Saison en anglais : `1.27`, `0.72` — clés absentes
  - Tendance : totaux arrondis des 5 mois passés — clés absentes
  - Tendance : novembre réel puis « +278 € prévu » — clé absente
  - Tendance en anglais : `€1,020`, `€2,043`, `+€278` — clés absentes
  - E2E : `stats.evolution.todayLabel` lue après ouverture de Statistiques — clé absente

## Green

- Fichiers : `lib/domain/money.dart`, `lib/domain/stats/nice_ticks.dart`, `lib/domain/stats/category_breakdown.dart`, `lib/application/stats.dart`, `lib/ui/widgets/chart_labels.dart`, `lib/ui/screens/stats/{evolution,categories,season,trend}_tab.dart`, `lib/l10n/app_{fr,en}.arb` (+ l10n générés)
- Changement : `Money.formatRounded` et `niceTicks` (pas 1 / 1,5 / 2 / 3 / 5 × 10^k) ; `Evolution.budget` ; Évolution : axes, étiquettes aujourd'hui / prévision / budget avec `Semantics` du montant exact, infobulle, ligne de budget, montants au-dessus des barres de 7 jours ; donut : total au centre, infobulle au toucher (remplace le total au centre) ; Saison : coefficients, gras nov. / déc., ligne pointillée à 1,00 et légende ; Tendance : totaux (+ « +X prévu »). Chevauchement : `visibleLabels` masque les étiquettes de l'Évolution qui se recouvrent.
- Suite : 718 réussis / 0 échoué (baseline 693) ; e2e `stats_chart_values` passe ; lint propre
- Questions ouvertes : le masquage des chevauchements ne couvre que l'Évolution (pas Saison / Tendance) ; l'étiquette de budget de Tendance passe à gauche pour ne pas heurter le total de novembre

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/widgets/chart_labels.dart:17 — `visibleLabels` (masquage du chevauchement) n'a aucun test : un bug passerait inaperçu — ajouter un test unitaire de la fonction pure (rects qui se recouvrent / se touchent).
  - lib/ui/screens/stats/season_tab.dart:239 — barres de nov./déc. en `p.ink` sur `DarkCard` (fond `p.ink`) : barres invisibles (code antérieur au ticket, non introduit ici) — utiliser une couleur contrastée (p.accent / p.card).
  - lib/ui/screens/stats/trend_tab.dart:125 — total de novembre « 2 043 € · +278 € prévu » à 10 pt dans une colonne d'environ 45 dp : passe à la ligne sur 3 lignes — vérifier visuellement ou mettre le prévu sur une 2e ligne explicite.
  - lib/ui/screens/stats/season_tab.dart:216 — corps 9 pt non adapté à un grand `textScaler` — envisager `FittedBox`.

## Answer

- Domaine : `Money.formatRounded(locale)` (euro arrondi au demi supérieur, sans centimes) et `niceTicks(max, count)` (`lib/domain/stats/nice_ticks.dart`, pas de 1, 1,5, 2, 3 ou 5 × 10^k).
- Évolution : axes à graduations rondes, étiquettes aujourd'hui / prévision / budget (`Semantics` au montant exact), infobulle au toucher ; 7 derniers jours avec montant arrondi au-dessus et « lun. 23 » dessous. Masquage des chevauchements (`visibleLabels`, `lib/ui/widgets/chart_labels.dart`) sur Évolution, où les étiquettes sont placées librement ; Saison et Tendance ont une colonne par barre.
- Donut : total et « dépensé » au centre, infobulle catégorie · montant · part au toucher.
- Saison : coefficient au-dessus de chaque barre, gras pour le mois en cours et le suivant, légende des pointillés à 1,00. Les barres de ces deux mois passent de `ink` à `accent` (elles étaient invisibles sur la carte sombre).
- Tendance : total au-dessus de chaque barre, mois en cours « réel » puis « +prévu prévu » sur une 2e ligne.
- Vérifié : 718 tests verts (baseline 693), `just lint` propre, `just e2e-file stats_chart_values`.
