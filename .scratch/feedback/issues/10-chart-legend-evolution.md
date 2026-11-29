# Graphiques lisibles : légende partagée, cartes claires, onglet Évolution

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Lisibilité des graphiques, règles 1 à 4 et 7)

## À faire

- `lib/ui/widgets/chart_legend.dart` : `ChartLegend(items: [ChartLegendItem(marker:, label:, value:)])`, marqueurs trait plein, pointillé, tirets, carré, carré hachuré, rond ; grille 2 colonnes (ou ligne qui passe à la ligne), filet au-dessus, libellé 11 et valeur 11 / w600 tabulaire à droite. `Semantics` liste, chaque item « <libellé>, <valeur> ». Racine `Key('chart.legend')`.
- `lib/ui/widgets/chart_card.dart` (ou extension de `PastelCard`) : carte claire de graphique (couleur de palette ou blanc, rayon 26, padding 18, titre 12 w500, sous-titre à droite).
- Onglet Évolution (`evolution_tab.dart`), conforme à la maquette :
  - carte `a1`, titre « Cumul des dépenses », date du jour à droite, montant puis « → <prévu> prévu » ;
  - tracé : cumul du mois (trait `ink` + aire claire), projection (pointillé), moyenne 3 mois (tirets gris), même mois N−1 (tirets `accent`), budget (tirets fins) ; point du jour ; plus aucune étiquette de valeur sur le tracé ; graduations ≥ 10 avec liseré ;
  - axe x « 1 nov. · 8 · 15 · 22 · 30 nov. » ;
  - `ChartLegend` : Ce mois, Projection, Moy. 3 mois, <mois N−1>, Budget, avec valeurs ; une série sans donnée (pas d'historique) disparaît du tracé et de la légende ;
  - « Dépenses par jour » : carte `a2`, valeurs ≥ 10 au-dessus des barres, rien pour un jour à 0 €, aujourd'hui en `accent`.
- Si le domaine ne fournit pas les cumuls journaliers de la moyenne 3 mois et du mois N−1, les ajouter dans `lib/application/stats/` (fonction pure, testée).
- Vérifier visuellement contre la maquette (`?screen=stats`, onglet Évolution), palettes Pastel et Océan.

## Critères d'acceptation

- [ ] L'onglet Évolution n'a plus de carte noire ; la carte suit `a1` de la palette.
- [ ] Une légende liste Ce mois (2 043 € avec DemoData), Projection, Moy. 3 mois, le mois N−1 et Budget, chacun avec sa valeur.
- [ ] Aucun montant n'est dessiné sur les courbes ; les graduations sont lisibles (≥ 10).
- [ ] Sans historique (base vide hors mois courant), Moy. 3 mois et N−1 n'apparaissent ni sur le tracé ni dans la légende.
- [ ] La légende est lue par TalkBack comme une liste « libellé, valeur ».
- [ ] E2E : ouvrir Statistiques, voir la légende d'Évolution.
