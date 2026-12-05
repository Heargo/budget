# Spec : associations bancaires (N)

Status: ready-for-agent
Date: 2026-12-04

## But

Retour d'usage : associer une opération de l'app à une transaction bancaire n'est pas assez ergonomique. Il faut passer par l'écran Correction d'écart (pointage par période, tolérance, filtres, mode sélection) ou par les cartes de Régularisation une à une.

La refonte part de l'**historique de la banque**. Un écran **Associations** le liste au format de la liste des opérations. Toucher une transaction ouvre un drawer avec trois options : lier automatiquement, choisir une opération, ou l'ajouter comme nouvelle opération. Les listes d'opérations montrent le **statut bancaire** de chaque opération : liée, en attente ou introuvable.

Synchro ne garde que la carte « Écart de solde », avec les trois compteurs et un ajustement confirmé. L'écran Correction d'écart et les cartes de Régularisation transaction par transaction disparaissent.

**La maquette fait foi** : textes, ordre, icônes, couleurs et comportements. En cas de doute, ouvrir la maquette plutôt que deviner.

- `docs/product/maquette/index.html?screen=assoc` : écran Associations et drawer.
- `?screen=sync` : cartes Associations et Écart de solde.
- `?screen=ops` et l'accueil : icônes de statut.
- `?screen=ops`, ouvrir Carrefour City : bandeau de l'écran Modifier.

## Note technique : historique local, pas de synchro à l'ouverture

- L'historique de la banque est celui **déjà conservé localement**, dans la table `BankTransactions` alimentée par la synchro (`importNew`). L'écran Associations ne lit **que** cette table et les opérations locales.
- **Aucun appel à la banque à l'ouverture d'Associations**, ni au changement de filtre ou de compte. L'historique ne se met à jour qu'au bouton « Synchroniser maintenant » et aux synchros automatiques existantes (quotidienne et au lancement, ADR 0005). L'écran se rafraîchit seul quand une synchro écrit (flux Drift).
- Le solde de la banque est celui de la dernière synchro. Il est déjà stocké dans le `BalanceGapItem` ouvert du compte.

## Décisions

### Statut bancaire d'une opération

Le statut est calculé, jamais stocké.

| Statut | Libellé | Règle | Icône (14 px, à la place de la chaîne) | Couleur |
| --- | --- | --- | --- | --- |
| Liée | « Liée à la banque » | l'opération a une `bankReference` | chaîne (`link`) | `#8A8A92` |
| En attente | « En attente de la banque » | non liée, datée d'aujourd'hui ou des `bankDateDaysAfter` (5) jours précédents | horloge | `#8A8A92` |
| Introuvable | « Introuvable à la banque » | non liée, plus ancienne que 5 jours | chaîne brisée (`unlink`) | `#B42318` |
| Non saisie | « Non saisie dans l'app » | transaction bancaire qu'aucune opération ne porte | cercle avec un plus | `#B5600B` |

Une opération **sans statut** garde sa pastille de source (« Manuel », « Importé », « Ajustement »). Une opération n'a pas de statut quand elle est dans l'un de ces cas :

- elle est un ajustement de solde ;
- elle est datée dans le futur ;
- son compte n'est pas lié à la banque (aucune transaction bancaire stockée pour ce compte) ;
- elle est antérieure à la plus ancienne transaction bancaire connue, tous comptes liés confondus (historique hors de portée de la banque : la fenêtre est celle de la connexion, pas du compte ; décidé en N05) ;
- elle est importée et non liée (règle existante : une importée n'est jamais « non trouvée »).

Ces exclusions évitent que des années d'historique importé s'affichent « Introuvable ».

Les virements sont stockés en deux jambes. Chacune est une opération de son compte, avec son propre statut et sa propre `bankReference`.

### Lien opération ↔ transaction bancaire

- Une transaction bancaire est liée à **au plus une** opération, et une opération à au plus une transaction (`bankReference`). Lier défait l'ancien lien **des deux côtés** :
  - l'ancienne opération perd sa `bankReference` et repasse en `manual` si elle était `matched` ;
  - l'ancienne transaction bancaire redevient non saisie.
- Lier passe l'opération en `matched`, sauf si elle est `bank`. La date de l'opération ne change pas : la date de l'app fait foi, comme en Q07.
- **Montant différent** : un avertissement s'affiche avant de lier, avec la pastille « Écart de montant », le titre « Montants différents », les deux montants et l'écart. Il propose **Lier et corriger**, qui remplace le montant de l'opération par celui de la banque, et **Annuler**, qui ne fait rien et laisse le drawer ouvert. Un montant identique lie sans avertissement.
- **Délier** : l'opération perd sa `bankReference`, et `matched` repasse en `manual`. Une opération `bank` garde sa source.
- Après chaque lien, déliaison ou ajout, un toast s'affiche avec **Annuler**, qui remet l'état d'avant (montant, source, liens).
- Le statut `pending`/`done` de `BankTransactions` reflète le lien : `done` si une opération porte la référence, `pending` sinon. Le statut `ignored` disparaît : les lignes ignorées existantes repassent `pending` (migration Drift) et apparaissent comme non saisies.

### Liaison automatique (drawer)

- Candidates : **toutes** les opérations locales de **même montant exact** (au centime, signe compris), dont la date est à **3 jours au plus** de la date de la banque, avant ou après. Le mois précédent est inclus.
- Retenue : la plus proche en date. À égalité, la plus récente.
- **Aucune autre règle** : ni compte, ni libellé, ni statut de l'opération. Demande explicite de l'utilisateur. Une opération déjà liée ailleurs peut être retenue, et son ancien lien est alors défait.
- Distincte du rapprochement automatique de la synchro (`reconcile`, −2/+5 jours), qui ne change pas.

### Ajouter comme nouvelle opération

- Crée une opération de source `bank`, déjà liée : montant, date et compte de la banque.
- Le libellé est le libellé normalisé (`normalizeLabel`). La catégorie est proposée par une règle apprise qui correspond, sinon Divers pour une dépense et Autre revenu pour un revenu. Elle se change ensuite dans l'écran Modifier.
- Option grisée si la transaction est déjà liée.

### Écart de solde (Synchro)

- La carte reste par compte lié, alimentée par le `BalanceGapItem` ouvert de la dernière synchro.
- **Solde app** : en direct. **Solde banque** : celui de la dernière synchro. **Écart** = app − banque, recalculé à chaque lien, ajout ou correction.
- Au-dessus des soldes, trois compteurs du compte avec leur icône : **En attente**, **Introuvables**, **Non saisies**.
- **Corriger l'écart** ouvre un avertissement avec la pastille « Ajustement de solde » et le titre « Corriger l'écart ? ». Il montre la ligne de l'opération qui sera créée (icône de catégorie, « Ajustement de solde », « Divers · Courant · aujourd'hui », montant), puis rappelle ce qui reste non associé. Boutons : **Annuler** et **Créer l'ajustement**.
- L'ajustement est celui de Q05 : source `adjustment`, Divers si négatif, Autre revenu si positif, il compte partout. Il aligne l'app **exactement** sur la banque, saisies en attente comprises (demande de l'utilisateur). Après création, la carte passe à l'état fait, « Écart corrigé · ajustement de −84,60 € ».
- Écart nul : « Les soldes de l'app et de la banque sont identiques. », sans bouton.

### Ce qui disparaît

| Quoi | Remplacé par |
| --- | --- |
| Écran Correction d'écart, « Pointer avec la banque » de la feuille de compte | Associations, et la carte Écart de solde |
| Cartes de Régularisation Nouvelle transaction, Écart de montant, Libellé à lier, Virement interne, Saisie non trouvée | Associations (drawer), icônes de statut |
| Sceau certifié (Q07) | Icône chaîne |
| « Ignorer » une transaction bancaire, « Payé en espèces », « Lier + créer une règle » | rien : voir ci-dessous |

Trois capacités disparaissent sans remplacement :

- **Ignorer une transaction bancaire.** Elle reste non saisie.
- **Payé en espèces.** Une telle opération sera « Introuvable ». Les marques existantes sont supprimées par migration.
- **Création de règles depuis Régularisation.** Les règles existantes restent appliquées (catégorie proposée, rapprochement de la synchro) et listées dans Synchro. `addRule` ne garde que les usages qui existent encore.

**Pas de code mort** : chaque ticket supprime ce qu'il remplace, avec :

- les types, providers, branches de `switch` et décisions devenus inutiles ;
- les clés l10n fr et en ;
- les tests et E2E de l'ancien comportement ;
- les colonnes et tables de base devenues inutiles (migration Drift).

Avant de rendre le ticket, une recherche (`grep`) des symboles retirés ne doit rien renvoyer dans `lib/`, `test/` et `integration_test/`.

## Hors périmètre

- Liens plusieurs-à-un (une transaction bancaire pour deux opérations).
- Les transactions bancaires en attente (non comptabilisées) d'Enable Banking.
- Une nouvelle façon de créer des règles apprises.
