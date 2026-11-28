# Statistiques : chiffres sur les graphiques

Status: ready-for-agent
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
