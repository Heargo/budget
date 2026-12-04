# Glossaire

Le vocabulaire de budget. Les décisions qui le fondent sont dans `docs/adr/`.

## Argent

- **Compte** : un compte bancaire suivi par l'app (courant, joint, livret). Il a un solde, éventuellement lié à un compte Enable Banking.
- **Opération** : un mouvement sur un compte. Trois types : **dépense** (montant négatif, catégorie de dépense), **revenu** (positif, catégorie de revenu), **virement** (paire de mouvements opposés entre deux comptes de l'utilisateur, exclue des dépenses et des revenus).
- **Catégorie** : classe d'opérations, de type dépense ou revenu, avec une icône, une couleur et un budget mensuel optionnel (dépense seulement).
- **Budget** : plafond mensuel de dépenses, par compte ou par catégorie. Le budget global est la somme des budgets des comptes (à défaut, celle des catégories). La **répartition** compare la somme des budgets des catégories à celle des comptes : non réparti, réparti ou dépassement. Rapporté à une **période** (jour, semaine, mois, année) au prorata des jours.
- **Compte par défaut** : le compte présélectionné à la saisie et dans Comptes ; l'accueil peut s'ouvrir dessus.

## Récurrence et prévision

- **Paiement programmé** : une opération qui se répète selon une **récurrence** (intervalle de N jours, semaines ou mois ; fin jamais, à une date, ou après N fois). Une **échéance** est une occurrence datée. Un paiement programmé peut être **en pause** : il ne crée plus d'opération et ne compte plus dans les prévisions. Une saisie datée dans le futur devient un paiement programmé à une seule échéance.
- **Dépenses variables** : les dépenses qui ne viennent pas d'un paiement programmé. Leur **moyenne journalière** est calculée sur les 3 mois précédents.
- **Coefficient saisonnier** : pour un mois de l'année, le rapport entre ses dépenses et le mois moyen de la même année, moyenné sur les années précédentes.
- **Habitude annuelle** : une dépense qui revient à la même période deux années de suite au moins (Noël, anniversaire, soldes, vacances). Activée, elle s'ajoute aux prévisions ; désactivée ou **supprimée** (retirée des listes pour de bon), ses dépenses redeviennent variables.
- **Prévision du mois** : dépenses passées + moyenne journalière × jours restants × coefficient saisonnier + échéances restantes + habitudes annuelles du reste du mois.
- **Solde prévu** : le solde d'un compte jour par jour sur 30 jours, avec échéances, virements, habitudes annuelles et (au choix) dépenses variables estimées.

## Banque

- **Enable Banking** : l'API d'open banking utilisée (offre gratuite, comptes de l'utilisateur seulement).
- **Accès bancaire** : le consentement donné à la banque via Enable Banking, valable une durée limitée (jusqu'à 180 jours) ; il faut le **renouveler**.
- **Synchro** : récupération des transactions bancaires, au lancement si la dernière a plus de 24 h et à la demande ; jamais en arrière-plan (ADR 0005).
- **Transaction bancaire** : un mouvement tel que la banque le rapporte (libellé brut, montant, date, référence).
- **Rapprochement** : lier une transaction bancaire à une saisie manuelle. Une opération rapprochée a la source **rapprochée**. Une opération de source banque ou rapprochée est **validée par la banque** : la banque fait foi pour son montant (le changer ou la supprimer demande une confirmation), pas pour sa date. La date de l'app fait foi, car la banque passe les opérations avec retard ; la date de la banque reste sur la transaction bancaire liée, à titre d'info.
- **Régularisation** : l'écran où l'utilisateur traite ce que le rapprochement automatique n'a pas su décider : nouvelle transaction, écart de montant, libellé à lier, virement interne, saisie non trouvée.
- **Correction d'écart** : l'écran qui explique un écart entre le solde de l'app et celui de la banque en **pointant** les saisies d'un compte avec l'historique de la banque sur une période. Une saisie peut être **pointée** (même montant, décalage toléré), **à confirmer** (libellé différent), **absente de la banque**, **en attente à la banque** (moins de 5 jours) ; une transaction bancaire sans saisie est **manquante dans l'app**. L'écart est **expliqué** quand seules les saisies en attente le justifient.
- **Ajustement de solde** : opération de dernier recours qui annule la part d'un écart que l'historique bancaire n'explique pas ; une dépense ou un revenu ordinaire (catégorie au choix) qui compte partout, mais n'est jamais rapproché d'une transaction bancaire.
- **Règle apprise** : un motif de libellé bancaire (`PAYPAL *SPOTIFY*`) associé à une catégorie ou à une saisie récurrente, appliqué automatiquement aux synchros suivantes.
- **Libellé** : le nom qu'on donne à une opération (« Pizza Nonna »). Facultatif à la saisie ; vide, c'est le nom de la catégorie. À distinguer du libellé brut de la transaction bancaire.

## Données

- **Sauvegarde** : un fichier JSON lisible avec toutes les données de l'app, sans les secrets bancaires (ADR 0007). **Restaurer** une sauvegarde remplace toutes les données.
- **Import tableur** : l'entrée de l'historique d'une autre app depuis son export `.xlsx` (feuilles Dépenses, Revenus, Transferts). Une opération importée a la source **importée** ; elle peut être rapprochée mais ne devient jamais une « saisie non trouvée ».
- **Correspondance** : à l'import, l'association d'un compte ou d'une catégorie du fichier à un compte ou une catégorie de l'app (existant ou nouveau).
