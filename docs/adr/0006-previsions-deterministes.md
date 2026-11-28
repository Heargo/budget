# 0006 Prévisions déterministes

Status: accepted (2026-11-27)

Les prévisions sont des formules explicables, pas un modèle appris :

- **Classification unique** : chaque dépense passée est dans une seule part. `scheduled` : elle porte un `scheduledPaymentId`, ou correspond à une occurrence d'un paiement programmé (même compte, montant à 1 € près, ±3 jours d'une occurrence de sa récurrence, prolongée en arrière, libellé proche ou même catégorie). `habit` : elle appartient à une habitude annuelle activée. `variable` : tout le reste. Une habitude désactivée redevient `variable`.
- **Prévision du mois** = dépenses passées du mois + moyenne journalière des dépenses `variable` des 3 mois précédents × jours restants × coefficient saisonnier du mois + échéances programmées restantes du mois + habitudes annuelles activées tombant dans le reste du mois. Aucune dépense n'est comptée dans deux parts.
- **Coefficient saisonnier** d'un mois = moyenne, sur les années précédentes disponibles, de (dépenses `variable` du mois / dépenses `variable` mensuelles moyennes de cette année). Sans historique, 1.
- **Habitude annuelle** : un groupe de dépenses de même catégorie (ou de libellé proche), hors dépenses `scheduled`, présent dans la même fenêtre de ±15 jours deux années de suite au moins ; montant estimé = moyenne des occurrences, au moins 30 €. Un groupe régulier (dépenses dans au moins 6 des 12 derniers mois) n'est jamais une habitude : la moyenne journalière et la saisonnalité le couvrent. Dans l'onglet Saison, les habitudes sont triées par montant ; seules celles d'au moins 50 € sont visibles, les autres sont repliées mais comptent toujours si elles sont activées.
- **Solde prévu** jour par jour : solde actuel + échéances (avec leurs récurrences) + virements programmés + habitudes annuelles − dépenses variables estimées (moyenne journalière variable × coefficient saisonnier du mois du jour), cette dernière part étant désactivable.

Chaque chiffre affiché peut être expliqué à l'utilisateur (« dont ~120 € Black Friday »).
