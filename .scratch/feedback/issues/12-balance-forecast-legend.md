# Graphique Solde prévu lisible (Comptes)

Status: ready-for-agent
Type: task
Blocked by: U10
UI: oui

Spec: `../spec.md` (Lisibilité des graphiques, règles 1 à 4 et 8)

## À faire

- `balance_forecast_card.dart` : carte blanche (plus de `DarkCard`), titre « Solde prévu · <compte> », « 30 jours » à droite, conforme à la maquette (`?screen=accts`).
- Tracé : aire `a1`, trait `ink`, points d'échéance (rentrée `a2`, prélèvement blanc), point bas plein ; ligne 0 € orange si le solde passe sous zéro ; graduations ≥ 10 avec liseré blanc ; plus d'étiquette « Point bas » ni de montant sur la courbe (G06 : la valeur touchée s'affiche dans le bandeau au-dessus du tracé, pas sur la courbe).
- `ChartLegend` (U10) sous l'axe : Solde prévu, Rentrée, Prélèvement, Point bas.
- Tuiles « Dans 30 jours » et « Point bas · <date> » sur fond `bg`, interrupteur des dépenses variables : comme la maquette.
- Vérifier visuellement contre la maquette, palettes Pastel et Océan.

## Critères d'acceptation

- [ ] La carte Solde prévu est blanche ; la légende nomme les 4 repères.
- [ ] Aucun montant n'est écrit sur la courbe ; toucher un jour affiche toujours son solde (G06) hors du tracé.
- [ ] Graduations ≥ 10, lisibles quand la courbe passe dessus.
- [ ] E2E : onglet Comptes, voir la légende du solde prévu.
