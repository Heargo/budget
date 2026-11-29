# Graphiques lisibles : onglets Catégories, Saison, Tendance

Status: ready-for-agent
Type: task
Blocked by: U10
UI: oui

Spec: `../spec.md` (Lisibilité des graphiques, règles 1 à 7)

## À faire

Avec `ChartLegend` et la carte claire de U10, conforme à la maquette (`?screen=stats`) :

- **Catégories** (`categories_tab.dart`) : carte blanche « Répartition des dépenses » ; donut 150 centré (total au centre) ; légende en lignes sous le donut : pastille 12, nom (ellipse si trop long), % (gris, aligné à droite), montant (w600, aligné à droite), filet entre lignes. `Key('stats.categories.legend')` conservée. Couleurs du donut distinctes entre catégories voisines.
- **Saison** (`season_tab.dart`) : carte `a2` « Saisonnalité · <années> » ; coefficients affichés (≥ 10) seulement pour les mois prévus (mois en cours et suivant) et les écarts marqués (≥ 1,15 ou ≤ 0,95) ; ligne pointillée du mois moyen visible ; `ChartLegend` : Mois prévus, Autres mois, Mois moyen (×1,00) ; texte d'explication de la maquette. Sans historique suffisant (coefficients tous à 1,00 faute de données) : message « Pas encore assez d'historique » à la place des barres.
- **Tendance** (`trend_tab.dart`) : carte `a3` « 6 derniers mois », sous-titre « <mois début> → <mois fin> » ; barres réelles, part prévue du mois en cours hachurée ; valeur de chaque mois **sous** son libellé (≥ 11, w600), plus rien au-dessus des barres ni sur la ligne budget ; `ChartLegend` : Réel, Prévu d'ici fin <mois> (+<montant>), Budget <montant>. Un mois sans donnée affiche « — », pas « 0 € » ; si aucun mois passé n'a de données, message d'historique insuffisant.
- Vérifier visuellement contre la maquette, palettes Pastel et Océan.

## Critères d'acceptation

- [ ] Aucun des trois onglets n'a de carte noire.
- [ ] Catégories : chaque ligne de légende tient sur une ligne (nom, %, montant) à 360 dp de large.
- [ ] Saison : seuls les mois prévus et les écarts marqués portent un chiffre ; la légende nomme les 3 repères ; historique vide → message.
- [ ] Tendance : la valeur de chaque mois est sous son libellé ; la légende donne la part prévue et le budget ; aucun texte ne chevauche la ligne budget.
- [ ] Tous les chiffres de ces graphiques font au moins 10.
- [ ] E2E : parcourir Catégories, Saison, Tendance et voir chaque légende.
