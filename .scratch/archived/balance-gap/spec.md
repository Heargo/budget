# Spec : correction d'écart (Q)

Status: ready-for-agent
Date: 2026-12-03

## But

Retour d'usage : le solde d'un compte dans l'app est **plus élevé** que celui de la banque, alors que le retard des paiements à la banque devrait faire l'inverse. Des opérations ont été oubliées, saisies en double, sur le mauvais compte ou au mauvais montant, et la carte « Écart de solde » de Régularisation (`BalanceGapItem`, accusé de réception seulement) ne dit pas lesquelles.

L'écran **Correction d'écart** pointe, pour un compte et une période, chaque saisie de l'app avec l'historique de la banque, comme on pointe un relevé : ce qui correspond est coché, ce qui manque d'un côté ou de l'autre est listé avec une action, et l'écart est décomposé jusqu'à ce qu'il soit expliqué. Une même opération peut avoir plusieurs jours d'écart entre l'app et la banque.

Maquette : `docs/product/maquette/index.html?screen=gap`, ou Synchro › carte « Écart de solde » › « Corriger l'écart ». Données de démo : Compte courant, app 2 148,62 €, banque 2 064,02 €, écart +84,60 €.

## Pourquoi l'écart existe malgré la synchro

La synchro ne voit que ses fenêtres (30 jours à la première, puis depuis la dernière moins 7 jours) et ne rapproche qu'à −2/+5 jours. Restent hors de sa vue : les opérations d'avant la connexion de la banque (historique importé ou saisi), les transactions **ignorées** en Régularisation, les rapprochements faux (une saisie liée à la mauvaise transaction), les saisies en double ou sur le mauvais compte. Le pointage relit tout l'historique bancaire de la période, quel que soit le statut des transactions.

## Décisions

### Entrées et périmètre

- Un compte lié à la banque. Entrées : la carte « Écart de solde » de Régularisation (bouton « Corriger l'écart », qui remplace l'accusé de réception seul) et la feuille du compte (écran Comptes, « Pointer avec la banque »).
- **Période** : du 1er d'un mois à aujourd'hui. Par défaut le mois en cours ; « Remonter d'un mois » recule d'un mois à la fois, jusqu'à ce que la banque ne fournisse plus rien (Enable Banking : souvent 90 jours, parfois plus). Un compte sans accès bancaire valide ne peut pas être pointé (message, lien vers Renouveler l'accès).
- **Historique de la banque** : à l'ouverture et à chaque changement de période, l'écran demande à la source (`BankSource.fetchTransactions(accountId, from, today)`) les transactions de la période, et le solde (`fetchBalance`, même préférence de type que la synchro : comptabilisé d'abord). Les transactions déjà connues (`BankTransactions`, tout statut) sont reprises par leur référence, sans doublon. Rien n'est écrit tant que l'utilisateur n'agit pas.
- **Solde app** : le solde du compte au jour d'aujourd'hui (pas les échéances futures).
- **Écart** = solde app − solde banque.

### Pointage (domaine pur)

`GapReview pointAccount({accountId, entries, bank, from, today, toleranceDays, rejected})` dans `lib/domain/reconciliation/` :

1. **Validées par la banque** : une saisie de source `bank` ou `matched` dont `bankReference` est dans l'historique : paire certaine.
2. **Pointées** : pour chaque transaction bancaire restante (de la plus ancienne à la plus récente), les saisies libres du compte de **même montant** et à **±tolérance jours** (défaut 7 ; choix 3, 7, 15). Parmi elles, celles au libellé proche (`normalizeLabel` + règles apprises, comme `_sameLabel`) passent devant, puis la plus proche en date. Libellé proche ⇒ paire **pointée** ; sinon ⇒ paire **à confirmer**. Une paire refusée (« Pas la même ») n'est plus proposée.
3. **Manquantes dans l'app** : transactions bancaires sans paire. Si une saisie de même montant existe hors tolérance, le texte la signale (« Une saisie de même montant existe à 12 j »).
4. **En attente à la banque** : saisies sans paire datées de moins de `bankDateDaysAfter` (5) jours : normal, la banque a du retard.
5. **Absentes de la banque** : les autres saisies sans paire.

Un virement interne est une saisie comme une autre sur le compte pointé (sa jambe sur ce compte). Les opérations futures (paiements programmés) n'entrent pas.

**Décomposition de l'écart** (somme exacte, en centimes) : manquantes dans l'app (− leurs montants) + absentes de la banque (+ leurs montants) + en attente (+ leurs montants) + **avant la période** (le reste). Les paires à confirmer ont le même montant : elles comptent pour 0. L'écart est **expliqué** quand il ne reste ni manquante, ni absente, ni paire à confirmer, ni reste « avant la période » : seules les saisies en attente l'expliquent.

### Actions

| Ligne | Actions |
| --- | --- |
| À confirmer | **C'est la même** (lier) · **Pas la même** (refuser la paire). « Tout confirmer » quand il y en a plusieurs. |
| Pointée (auto) | **Délier** (la paire est refusée, les deux lignes redeviennent libres). |
| Manquante dans l'app | **Ajouter · <catégorie>** (opération de source banque, catégorie proposée par règle apprise, sinon Divers ; la catégorie se change dans une feuille) · **Associer…** |
| Absente de la banque | **Associer…** · **Autre compte** (feuille de choix du compte ; déplace la saisie, et sa jambe s'il s'agit d'un virement : refusé si l'autre compte est le compte d'en face) · **Supprimer** (confirmation si validée par la banque, comme G01) |
| En attente | **Associer…** seulement. |

- **Associer…** passe l'écran en mode sélection : bandeau « Associer cette transaction à une saisie » (ou l'inverse) avec Annuler, la ligne choisie en tête, puis les lignes libres de l'autre côté, **sans limite de décalage**, triées par écart de montant puis de date, chacune avec « Associer ici » et un texte (« Même montant · 4 j de décalage », « Écart de 9,00 € : la saisie prendra le montant de la banque »).
- **Lier** (C'est la même, Associer ici, et les paires pointées au moment de Terminer) : la saisie passe en source `matched` avec la `bankReference` et **prend le montant de la banque** ; sa date reste la sienne. La transaction bancaire est enregistrée (ou passée) au statut `done`, et l'item de Régularisation ouvert qui la concerne est fermé.
- **Ajouter** : comme « Ajouter » d'une nouvelle transaction en Régularisation (`_fromBank`), avec le même effet sur la transaction bancaire et son item ouvert.
- Les actions s'appliquent tout de suite (un toast, sans annulation : l'opération reste modifiable dans Opérations). Le pointage est recalculé après chaque action.
- **Avant la période** non nul : carte « X € restent inexpliqués » avec **Remonter d'un mois** et, en dernier recours, **Ajuster le solde** : une opération d'ajustement datée d'aujourd'hui du montant qui annule le reste, libellé « Ajustement de solde ». C'est une **opération comme les autres** : une dépense si le montant est négatif (catégorie Divers par défaut), un revenu s'il est positif (Autre revenu par défaut), la catégorie se choisit dans le dialogue de confirmation ; elle compte **partout** (solde, dépenses, revenus, budget, statistiques, prévisions). Seule différence, sa source `adjustment` (nouvelle valeur de `TransactionSource`) : elle n'attend aucune transaction bancaire, donc n'est jamais une « saisie non trouvée » à la synchro ni une « absente de la banque » au pointage. Confirmation avant création. Visible dans Opérations avec un badge « Ajustement ». Sauvegarde JSON : la source est exportée et restaurée.
- **Terminer · écart expliqué** (visible quand l'écart est expliqué) : écrit les paires pointées non encore liées, ferme le `BalanceGapItem` du compte (décision `explained`), revient à Régularisation.

### Écran

- En-tête : retour, pastille d'état (« N points à traiter » / « Écart expliqué »), titre « Correction d'écart », sous-titre nom du compte · numéro.
- Carte blanche : Solde app (fond `soft`), Solde banque (fond `bg`), Écart en gros avec « L'app affiche plus que la banque » / l'inverse, la décomposition (une ligne par part non nulle : pastille de couleur, libellé avec le nombre, explication courte, montant signé), barre de progression « N / M opérations pointées · depuis le 1er nov. ».
- Réglages : **Période** (segment : mois en cours, mois précédent… et « Remonter d'un mois ») et **Décalage toléré** (segment ± 3 j, ± 7 j, ± 15 j).
- Filtres en pastilles avec compteurs : **À traiter** (défaut : à confirmer, manquantes, absentes), **En attente**, **Pointées** (validées par la banque, pointées, ajoutées).
- Liste groupée par jour (date banque pour une paire), récente en premier. Chaque carte : pastille de type, pastille de décalage « banque +4 j » quand les dates diffèrent, ligne BANQUE (fond `bg`, libellé brut en police mono, date, « ignorée à la synchro » le cas échéant) et/ou ligne SAISIE (fond `soft`), explication, boutons (≥ 48 dp de cible, principal noir).
- Clés : `gap.status`, `gap.gap`, `gap.part.<missing|absent|pending|before>`, `gap.tolerance.<3|7|15>`, `gap.period.back`, `gap.filter.<todo|pending|done>`, `gap.row.<bankRef|entryId>`, `gap.pick.cancel`, `gap.adjust`, `gap.finish`.

### Hors périmètre

- Paires plusieurs-à-un (une transaction bancaire pour deux saisies, ou l'inverse) : signalées comme manquante + absente, à traiter par Associer (le montant de la banque l'emporte) puis Supprimer.
- Pointage de plusieurs comptes à la fois ; transactions bancaires en attente (non comptabilisées) d'Enable Banking.
