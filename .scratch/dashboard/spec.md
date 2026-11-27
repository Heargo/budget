# Spec : accueil (D)

Status: ready-for-agent
Date: 2026-11-27

## But

L'écran principal : les dépenses du mois courant, comme dans la maquette.

## Décisions

- En-tête : bouton mois (« Novembre 2026 », changer de mois = mois précédents en lecture), boutons Synchro et Réglages ; titre « Dépenses du mois ».
- Filtre par compte en pastilles : Tous les comptes, puis chaque compte (nom court) ; le filtre s'applique à toute la page et est partagé avec Statistiques.
- Carte noire : « Dépensé en novembre », montant, « sur X de budget » ; anneau = dépensé / budget (budget du filtre = somme des budgets des catégories, ou budget du compte s'il est défini) ; « Prévision fin de mois » + note (part des habitudes annuelles, ou « saisonnalité incluse ») ; pastille d'état (Dans le budget si prévision ≤ 95 % du budget, Serré si ≤ 100 %, Dépassement prévu sinon) ; tuiles Reste à dépenser et Soit par jour (jours restants, aujourd'hui compris).
- Par catégorie : les 4 catégories les plus dépensées, cartes pastel (couleur de la catégorie), % du budget, barre ; « Tout voir » → Statistiques/Catégories.
- À venir ce mois : échéances programmées restantes du mois (dépenses).
- Dernières opérations : 6 dernières, icône de catégorie, libellé, date · compte, montant (revenu en vert), badge de source.
