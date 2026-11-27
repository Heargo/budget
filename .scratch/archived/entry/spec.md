# Spec : saisie (S)

Status: ready-for-agent
Date: 2026-11-27

## But

Saisir une dépense, un revenu ou un virement en quelques touches, programmer sa répétition et créer une catégorie à la volée, comme dans la maquette (écran Ajout et ses feuilles).

## Décisions

- Écran plein (sans barre de navigation) : fermer (×), titre « Nouvelle opération », segment Dépense / Revenu / Virement, montant (signe − / + selon le type), « Aujourd'hui · <aide> ».
- Catégories : titre « Catégorie de dépense » / « Catégorie de revenu » + bouton « + Nouvelle » ; grille 4 colonnes × 2 lignes, défilement horizontal au-delà de 8 ; tuile = icône dans un cercle + nom court ; sélection = contour noir et cercle noir. Pas de grille pour un virement.
- Lignes d'options (fond `bg`, arrondies) : **Compte** (ou **Depuis** + **Vers** pour un virement), valeur = nom du compte et solde à droite, chevron ; **Répétition**, valeur = résumé. Chaque ligne ouvre une feuille.
- Feuille Compte : grandes cartes pastel (icône banque, nom, •• numéro, solde, coche) ; pour un virement, le compte de l'autre côté n'est pas proposé.
- Feuille Répétition : 8 choix (Une seule fois, Chaque semaine, Toutes les 2 semaines, Chaque mois, Chaque trimestre, Chaque semestre, Chaque année, Tous les X jours…) ; pour « Tous les X », compteur − N + et unité jours/semaines/mois ; Fin : Jamais / À une date (± 1 mois) / Après N fois (± 1) ; résumé + 4 prochaines dates ; Valider.
- Feuille Nouvelle catégorie : Dépense/Revenu, nom, 12 icônes, 8 couleurs de la palette + couleur personnalisée (sélecteur), budget mensuel en saisie libre (dépense seulement, vide = aucun).
- Pavé numérique 3×4 (`,` et effacer), 2 décimales max, 8 caractères max.
- Enregistrer : montant > 0 obligatoire ; une opération répétée crée l'opération du jour et un paiement programmé à partir de la prochaine échéance. Message de confirmation (snack-bar).
