# Spec : libellés des opérations (K)

Status: ready-for-agent
Date: 2026-11-29

Maquette : `docs/product/maquette/index.html` (`?screen=add` : champ « Libellé » sous les catégories ; essai : Restaurants, 9 € puis 25 €, toucher une suggestion, taper « pi »).

## But

Retour d'usage :

1. « Il faut pouvoir ajouter un libellé custom à une transaction (l'ancienne app le permettait). »
2. « Selon les précédents libellés de la catégorie, l'ordre de grandeur du montant et la date (jour de la semaine, mois de l'année), proposer quelques libellés de suggestion, en plus d'un champ libre. Cliquer sur une suggestion remplit le champ libre. »

## Constat (code actuel)

- `Transaction.label` existe déjà, mais l'écran Ajout ne le laisse pas saisir. Il écrit le nom de la catégorie (`categoryName ?? l10n.segmentExpense`), ou `l10n.transferLabel` pour un virement (`add_screen.dart`, `_save`). Même chose pour un paiement programmé (`scheduleEntry`, `scheduleRepeat`).
- En modification (S04, G01), le libellé est recopié tel quel (`label: editing.label`). Changer la catégorie d'une saisie laisse l'ancien nom de catégorie comme libellé : c'est un bug, corrigé ici.
- En modification d'un paiement programmé (G03), `scheduledEdit.label` est aussi recopié tel quel.
- Des libellés réels existent déjà en base : commentaires de l'ancienne app (L02, `LegacyEntry.comment`), du tableur (E04), libellés bruts des transactions bancaires (`bank.rawLabel`, source `bank`).
- La liste des opérations (G01) et « Dernières opérations » de l'accueil affichent déjà `t.label` et la recherche de G01 porte déjà dessus.

## Décisions

### Champ Libellé

- Écran Ajout, sous la grille des catégories (sous « Compte de destination » pour un virement), au-dessus des lignes Compte et Répétition : titre « Libellé », champ texte d'une ligne (`Key('add.label')`), icône crayon, bouton « Effacer le libellé » quand il n'est pas vide.
- Facultatif. Indication à droite du titre : « facultatif · vide : <nom de la catégorie> », ou « suggestions : catégorie, montant, date » quand des suggestions s'affichent.
- Placeholder : le nom de la catégorie choisie ; pour un virement, le libellé par défaut actuel (`l10n.transferLabel`).
- Libellé enregistré = texte saisi, espaces de début et de fin retirés, espaces internes multiples réduits à un ; vide ⇒ comportement actuel (nom de la catégorie, ou `transferLabel`). 60 caractères au plus (`maxLength`, compteur masqué).
- Le champ n'ouvre pas le clavier tout seul : le focus automatique reste sur le montant (U01). `TextInputAction.done`, majuscule en début de phrase.
- Vaut pour dépense, revenu et virement (les deux jambes d'un virement portent le même libellé), pour une saisie future et pour une saisie avec répétition : le paiement programmé reçoit le libellé, et les opérations qu'il crée le jour venu aussi.

### Modification

- Opération (S04, G01) : le champ est prérempli avec le libellé si celui-ci diffère du nom de sa catégorie (comparaison sans casse) ; pour un virement, s'il diffère de `transferLabel`. Sinon il est vide, et le libellé suit la catégorie : changer de catégorie avec un champ vide enregistre le nom de la nouvelle catégorie.
- Une opération `bank` ou `matched` : le libellé reste modifiable même verrouillée (la banque fait foi pour le montant et la date, pas pour le libellé), sans demander « Modifier quand même ». Le libellé brut de la banque reste dans le dépôt de synchro : le rapprochement ne lit pas `Transaction.label` d'une opération déjà liée.
- Paiement programmé (G03) : même préremplissage ; le nouveau libellé vaut pour les prochaines opérations créées, pas pour celles déjà créées (comme le montant).

### Suggestions

- Jusqu'à **4 puces** sous le champ, sur une ligne qui défile horizontalement, `Semantics` en liste « Libellés suggérés ». Toucher une puce **remplace** le contenu du champ par ce libellé (curseur en fin), sans enregistrer ni fermer le clavier. La puce dont le libellé égale le champ (sans casse) est affichée sélectionnée (fond `ink`, texte blanc), les autres en contour `#D5D5DB` sur blanc ; hauteur 36, cible ≥ 48 dp.
- Pas de suggestions pour un virement (hors périmètre, voir plus bas).
- Recalculées à chaque changement de catégorie, de montant, de date ou de texte du champ.
- **Filtre par le texte saisi** : champ vide ⇒ les 4 meilleures. Texte qui égale une suggestion ⇒ pas de filtre (on peut encore en choisir une autre). Sinon, seuls les libellés qui **contiennent** le texte, sans casse ni accents (« pi » trouve « Pizza Nonna »). Aucun ⇒ la ligne de puces disparaît.

### Calcul des suggestions (domaine, Dart pur, déterministe : ADR 0006)

`suggestLabels(...)` dans `lib/domain/labels/` : entrée l'historique des opérations, la catégorie (id et nom), le montant saisi (centimes, absent si 0), la date de la saisie et le texte du champ ; sortie une liste ordonnée de libellés (4 au plus).

1. **Candidats** : opérations de la même catégorie, hors virements, datées au plus tard le jour de la saisie et au plus 2 ans (730 jours) avant ; hors source `bank` (libellés bruts du relevé, peu lisibles) ; libellé non vide et différent du nom de la catégorie (sans casse). L'opération en cours de modification est exclue.
2. **Regroupement** par libellé normalisé (espaces réduits, sans casse ; les accents comptent). Affichage : l'orthographe de l'occurrence la plus récente.
3. **Poids d'une occurrence** = récence × montant × jour × mois :
   - récence : `0.5^(âge en jours / 180)` (demi-vie de 6 mois) ;
   - montant : `min(a, b) / max(a, b)` des valeurs absolues (même montant 1 ; double ou moitié 0,5 ; ×10 : 0,1) ; vaut 1 si aucun montant saisi ;
   - jour : 2 si même jour de la semaine que la saisie, sinon 1 ;
   - mois : 2 si même mois de l'année, sinon 1.
4. **Score d'un libellé** = somme des poids de ses occurrences. Tri par score décroissant, puis date de la dernière occurrence la plus récente, puis ordre alphabétique (`fr`). Garder les 4 premiers, après le filtre par texte.

Effet voulu : un libellé fréquent et récent remonte ; à montant égal, celui du même jour (le vendredi soir pizza) et du même mois (le cadeau de décembre) passe devant ; un ordre de grandeur différent (9 € contre 45 €) recule.

Côté app : un provider (`labelSuggestionsProvider`, famille sur catégorie, montant, date, texte, id édité) lit les opérations par le dépôt existant et appelle `suggestLabels`. Pas de nouvelle table, pas de migration.

### Hors périmètre

- Suggestions pour les virements (par paire de comptes).
- Proposer la catégorie à partir du libellé tapé (l'inverse).
- Écran de gestion ou de fusion des libellés.

### Accessibilité et l10n

- Libellés fr / en : « Libellé » / « Label », « Effacer le libellé » / « Clear label », « Libellés suggérés » / « Suggested labels », textes d'indication.
- Les puces sont des boutons sémantiques avec état sélectionné ; le champ a un label sémantique « Libellé ».
