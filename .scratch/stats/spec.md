# Spec : statistiques (T)

Status: ready-for-agent
Date: 2026-11-27

## But

L'écran Statistiques de la maquette : en-tête noir, feuille claire arrondie, titre « Statistiques », 4 onglets (Évolution, Catégories, Saison, Tendance), pastilles de filtre de compte (partagées avec l'accueil).

## Décisions

- Les séries sont calculées dans `lib/domain/stats/` (pur) ; l'UI ne fait que dessiner (`fl_chart`, `CustomPainter` pour le donut).
- Évolution : carte a1 « Cumul des dépenses » (montant → prévu), courbe cumulée du mois (trait plein), projection jusqu'à la fin du mois (pointillés), moyenne des 3 mois (tirets gris), même mois N-1 (tirets accent), budget (ligne pointillée fine), légende ; tuiles « vs moyenne 3 mois » et « vs <mois> N-1 » ; carte a2 « Dépenses par jour » (7 derniers jours, barres, aujourd'hui en accent).
- Catégories : donut + légende (%), puis liste : icône, nom, écart au mois précédent (pastille), montant, barre vs budget, « Budget X · reste Y ».
- Saison : barres des 12 coefficients (mois courant et suivant en noir, ligne du mois moyen), tuiles « <mois suivant> prévu » et « <mois suivant> N-1 », liste des habitudes annuelles avec interrupteur, texte d'explication.
- Tendance : 6 derniers mois en barres, mois courant = réel + part prévue hachurée, ligne de budget ; carte noire « Comment est calculée la prévision ? ».
