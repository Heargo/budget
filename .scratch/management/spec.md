# Spec : gérer ses opérations, paiements programmés et habitudes (G)

Status: ready-for-agent
Date: 2026-11-28

Maquette : `docs/product/maquette/index.html` (`?screen=ops`, `?screen=sched`, Accueil › Tout voir, Comptes › Tout voir, Statistiques, écran Ajout en modification).

## But

Retours d'usage, une fois l'historique importé :

1. Il manque une liste des opérations où on peut les modifier, les supprimer, etc., avec un avertissement si l'opération a été validée par une synchro.
2. On ne peut pas ajouter une opération (paiement, revenu, virement) dans le futur.
3. On ne peut pas supprimer une habitude annuelle.
4. La plupart des graphiques n'ont pas de valeurs numériques visibles, ce qui les rend moins lisibles.
5. Il manque une liste des paiements programmés qu'on peut modifier, activer, désactiver, etc.

## Constat (code actuel)

- Les opérations ne se voient qu'à l'accueil (« Dernières opérations », 6 au plus). Toucher une ligne ouvre l'écran Ajout en modification (S04). Sur une opération `bank` ou `matched`, montant et date sont verrouillés, sans explication ; rien n'empêche ni ne prévient avant la suppression.
- Les transactions bancaires vues sont gardées par référence dans le dépôt de synchro (`BankSyncRepository.settle`). Supprimer l'opération liée ne la fait pas revenir à la synchro suivante, mais le solde de l'app ne correspond plus au relevé.
- La pastille date de l'écran Ajout (U02) est bornée à aujourd'hui.
- Les paiements programmés se voient compte par compte dans Comptes (`ScheduledSection`), triés par échéance, supprimables par balayage. On ne peut ni les modifier ni les mettre en pause : `ScheduledPayment` n'a pas d'état actif.
- Les habitudes annuelles sont détectées à chaque calcul (H01). Seul l'état désactivé est stocké (`AnnualHabits(key, enabled)`). Une habitude désactivée reste dans la liste.
- Graphiques sans chiffres : courbe du cumul (Évolution), barres des 7 derniers jours (Évolution), donut (Catégories), coefficients mensuels (Saison), barres des 6 mois (Tendance), courbe du solde prévu (Comptes). Les valeurs existent en `Semantics` pour certains, jamais à l'écran.

## Décisions

### Liste des opérations (G01)

- **Écran Opérations**, poussé depuis l'accueil : titre « Dernières opérations » suivi d'un lien « Tout voir ». Pas de nouvel onglet dans la barre du bas.
- **Contenu** : toutes les opérations, groupées par jour (« Aujourd'hui », « Hier », puis la date longue), la plus récente en haut ; total des dépenses du jour à droite de l'en-tête. Un virement s'affiche une fois (« Courant → Joint »), pas deux.
- **Filtres** : le mois (sélecteur de mois de U03, mois passés seulement), le compte (mêmes pastilles qu'à l'accueil, l'écran s'ouvre sur le filtre de l'accueil), le type (Tout / Dépenses / Revenus / Virements) et une recherche sur le libellé et le nom de la catégorie, sans accents ni casse. Le total des dépenses filtrées s'affiche sous les filtres.
- **Actions** : toucher une ligne ouvre l'écran Ajout en modification (S04) ; balayer vers la gauche supprime, après confirmation. Un virement se supprime en entier (les deux mouvements).
- **Badge de source** sur chaque ligne (Manuel, Banque, Rapproché, Importé), comme à l'accueil.
- **Avertissement banque** : une opération `bank` ou `matched` est **validée par la banque**.
  - En modification : un bandeau « Validée par la banque » en haut de l'écran Ajout explique que le relevé fait foi. Montant et date restent verrouillés (S04) ; un bouton « Modifier quand même » les déverrouille, après une confirmation qui prévient que le solde de l'app ne correspondra plus au relevé.
  - En suppression (liste ou écran Ajout) : la confirmation prévient que l'opération vient du relevé bancaire, que la synchro ne la recréera pas, et que le solde de l'app ne correspondra plus à la banque.
  - Une opération `matched` dont on change le montant ou la date garde sa source : l'écart est assumé par l'utilisateur.
- Une opération `imported` ou `manual` se modifie et se supprime sans avertissement.

### Opérations dans le futur (G02)

- La pastille date de l'écran Ajout accepte une date future, jusqu'au 31 décembre de l'année suivante. La pastille affiche « Demain » ou la date courte.
- **Une saisie datée dans le futur devient un paiement programmé**, pas une opération : avec « Une seule fois », c'est un paiement programmé à une occurrence (`RecurrenceEnd.count(1)`, début = la date choisie) ; avec une répétition, la récurrence commence à cette date (comme U02). Type : dépense → prélèvement (`bill`), revenu → `income`, virement → `transfer`.
- Il n'entre donc pas dans les dépenses du mois avant son jour. Il compte comme une échéance dans la prévision du mois, le solde prévu et « Prélèvements à venir » de l'accueil. `materializeDueOccurrences` le transforme en opération le jour venu, comme toute échéance.
- Le bouton Enregistrer devient « Programmer » quand la date est future ; le message de confirmation donne la date (« Programmé pour le 15 déc. »).
- En modification d'une opération existante (S04), la date reste bornée à aujourd'hui : on ne repousse pas une opération passée dans le futur.
- L'écran Opérations (G01) montre en tête une ligne « N opérations à venir », qui ouvre l'écran Paiements programmés (G03).

### Paiements programmés (G03)

- **Écran Paiements programmés**, poussé depuis Comptes (lien « Tout voir » de la section Programmés) et depuis la ligne « à venir » de G02.
- **Contenu** : tous les paiements, filtrables par compte (pastilles), en trois groupes : « Actifs » triés par prochaine échéance, « En pause », « Terminés » (récurrence épuisée, repliés). Chaque ligne : pastille jour + mois de la prochaine échéance, libellé, « <type> · <fréquence> », compte, montant. Un paiement à une seule occurrence a la fréquence « une fois ».
- **Nouvel état `active`** sur `ScheduledPayment` (défaut actif). Migration Drift (colonne non nulle, défaut vrai) ; la sauvegarde JSON porte `active`, un fichier sans ce champ se lit actif (pas de changement de version du format, ADR 0007).
- **Pause** : un interrupteur par ligne. Un paiement en pause n'est pas matérialisé et ne compte ni dans les prévisions (mois, solde prévu) ni dans « Prélèvements à venir ». Le réactiver ne rattrape pas les échéances passées pendant la pause : `materializedThrough` passe à la veille du jour de réactivation.
- **Modifier** : toucher une ligne ouvre l'écran Ajout en mode « Modifier le paiement programmé », prérempli (type, montant, catégorie, compte(s), libellé, répétition et date de début). Les changements valent pour les échéances à venir ; les opérations déjà créées ne changent pas. Bouton Supprimer avec confirmation (les opérations déjà créées restent, comme A02).
- La section Programmés de Comptes n'affiche plus que les paiements actifs du compte ; balayage pour supprimer conservé.

### Supprimer une habitude annuelle (G04)

- Dans Saison, chaque habitude a un bouton corbeille (cible de 48 dp, comme la maquette) ; le balayage vers la gauche fait la même chose, ici et dans la section Programmés de Comptes. Les deux **suppriment** l'habitude, après confirmation (un geste caché seul ne se découvre pas : retour U06). C'est plus fort que la désactiver : elle disparaît des listes et ne revient pas à la détection suivante.
- Pour la prévision, une habitude supprimée se comporte comme une habitude désactivée (H01) : ses dépenses redeviennent `variable` et retombent dans la moyenne journalière et la saisonnalité.
- **Stockage** : la table `AnnualHabits` passe de `enabled` à un état `enabled | disabled | deleted` (migration : `enabled = false` → `disabled`). La sauvegarde JSON porte l'état.
- **Annuler** : un message « Habitude supprimée · Annuler » de quelques secondes. Puis, en bas de la liste de Saison, une ligne « N habitudes supprimées » ouvre une feuille d'où on les restaure (elles reviennent activées).

### Chiffres sur les graphiques (G05, G06)

- **Règle commune** : les étiquettes d'un graphique arrondissent à l'euro, sans centimes (« 1 240 € »), séparateurs `intl` de la langue. Les valeurs exactes restent dans les `Semantics` et dans les infobulles au toucher. Une étiquette qui ne tient pas (barre trop étroite, chevauchement) se cache plutôt que de se superposer ; l'infobulle la donne toujours.
- **Évolution, cumul du mois** : axe des montants à gauche (0, milieu, haut : 3 graduations arrondies), jours en abscisse (1, 8, 15, 22, dernier jour). Point « aujourd'hui » étiqueté du montant dépensé, fin de la projection étiquetée du montant prévu, ligne de budget étiquetée. Toucher la courbe : infobulle jour + cumul (réel ou projeté).
- **Évolution, dépenses par jour** : montant au-dessus de chaque barre, jour de la semaine et quantième dessous (« lun. 23 »).
- **Catégories, donut** : total du mois au centre, sous-titre « dépensé ». Toucher une part : infobulle catégorie, montant, part.
- **Saison, coefficients** : coefficient au-dessus de chaque barre, deux décimales (« 1,06 » : une seule décimale confondrait 0,95 et 1,02), en gras pour le mois en cours et le suivant ; la légende dit que les pointillés valent 1,00.
- **Tendance, 6 mois** : total au-dessus de chaque barre ; pour le mois en cours, réel + « prévu » (« 1 180 € · +320 € prévu »).
- **Comptes, solde prévu (G06)** : axe des montants à gauche (bas, haut, et 0 s'il est dans l'intervalle, en rouge), dates en abscisse (aujourd'hui, J+10, J+20, J+30). Point bas marqué et étiqueté de son montant. Toucher la courbe : infobulle date + solde, et l'échéance du jour s'il y en a une.

## Hors périmètre

- Modifier ou supprimer plusieurs opérations à la fois.
- Export de la liste des opérations.
- Une opération future créée comme opération en attente (sans passer par un paiement programmé).
- Modifier une seule échéance d'un paiement programmé (« cette fois seulement »).
