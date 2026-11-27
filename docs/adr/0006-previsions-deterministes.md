# 0006 Prévisions déterministes

Status: accepted (2026-11-27)

Les prévisions sont des formules explicables, pas un modèle appris :

- **Prévision du mois** = dépenses passées du mois + moyenne journalière des dépenses variables des 3 mois précédents × jours restants × coefficient saisonnier du mois + échéances programmées restantes du mois + habitudes annuelles activées tombant dans le reste du mois.
- **Coefficient saisonnier** d'un mois = moyenne, sur les années précédentes disponibles, de (dépenses du mois / dépenses mensuelles moyennes de cette année). Sans historique, 1.
- **Habitude annuelle** : un groupe de dépenses de même catégorie (ou de libellé proche) présent dans la même fenêtre de ±15 jours deux années de suite au moins ; montant estimé = moyenne des occurrences.
- **Solde prévu** jour par jour : solde actuel + échéances (avec leurs récurrences) + virements programmés + habitudes annuelles − dépenses variables estimées (moyenne journalière × coefficient saisonnier du mois du jour), cette dernière part étant désactivable.

Chaque chiffre affiché peut être expliqué à l'utilisateur (« dont ~120 € Black Friday »).
