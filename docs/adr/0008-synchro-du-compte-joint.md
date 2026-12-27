# 0008 Synchro du compte joint entre deux téléphones

Status: accepted (2026-12-26)

Un compte joint, et lui seul, est tenu à jour sur deux téléphones, sur le réseau local et sans serveur, quand Budget est ouvert et déverrouillé sur les deux. Le principe et la partie réseau viennent de Nook ; le moteur est propre à Budget.

## Décision

### État complet plutôt que journal

- Chaque téléphone construit l'**état partagé** du compte : réglages, opérations, paiements programmés, catégories utilisées. Un échange porte l'état entier, compressé. Quelques milliers d'opérations font de l'ordre de 100 Ko.
- Chacun garde l'**état convenu**, celui de la dernière synchro. Ce qui a changé est la différence avec lui ; une opération absente de l'état courant mais présente dans l'état convenu a été supprimée. Ni journal, ni horloge logique, ni marque de suppression.
- Raison : toute écriture compte, d'où qu'elle vienne (saisie, banque, échéance, import), sans l'accrocher à chaque dépôt. Un oubli serait une perte silencieuse.
- Seule exception, pour l'affichage d'un désaccord : des déclencheurs temporaires de la base notent quel enregistrement du compte partagé vient d'être écrit (`share_touches`), et l'app le date aussitôt. Ce qui a changé reste la différence avec l'état convenu ; dater en relisant le compte coûtait une centaine de millisecondes par écriture à 5 000 opérations.

### Un échange, un seul téléphone fusionne

1. L'initiateur envoie son état et l'identifiant de son état convenu.
2. Le répondeur fusionne à trois versions (la sienne, la reçue, leur ancêtre commun), écrit le résultat en une transaction et le renvoie avec un nouvel identifiant.
3. L'initiateur l'écrit en une transaction. S'il a changé quelque chose pendant l'échange, il jette la réponse et recommence.

**Réponse perdue** : le répondeur garde son offre (nouvel identifiant, résultat, état reçu de l'autre) jusqu'à la synchro suivante. Si l'autre revient avec le nouvel identifiant, l'offre devient l'état convenu. S'il revient avec l'ancien, l'ancêtre commun est l'état que l'autre avait envoyé : ses changements déjà fusionnés ne créent ni doublon ni faux désaccord. Si c'est celui qui a fait l'offre qui initie, il envoie cet ancêtre. Si les deux ont une offre, la plus récente (numéro d'ordre) l'emporte. Des identifiants sans rapport arrêtent la synchro et demandent d'associer à nouveau.

### Association et réunion

- Avant « Partager ce compte », seul le compte offert voyage : le téléphone qui a scanné demande son état et calcule le résumé chez lui. Rien de lui ne part avant l'union. L'autre ne répond que si l'association est confirmée des deux côtés et le compte offert.
- La réunion apparie une opération pour une : même identifiant, sinon même référence bancaire, sinon même date, montant et libellé, sinon même date et montant. Deux mouvements qui ont chacun leur autre compte sur leur téléphone sont deux apports : aucune règle ne les apparie. Deux références connues comme `entry_reference` et différentes ne sont jamais réunies par la date et le montant ; la règle reste pour les provenances inconnues, sans quoi tout l'historique d'une banque sans `entry_reference` serait doublé.

### Catégories

- Une catégorie déjà présente sur un téléphone, sous son identifiant ou un identifiant associé, garde cet identifiant ; une opération dont la catégorie est déjà l'une de ces associées la garde. Le rapprochement par type et nom ne sert que pour une catégorie inconnue, et jamais avec une catégorie qui en représente déjà une autre : deux catégories de même nom restent deux.

### Échéances

- Les identifiants des échéances dépendent du paiement et de la date d'origine : deux téléphones créent les mêmes.
- Un virement programmé sans son autre compte ici est créé par l'autre téléphone tant que le compte est partagé. Ensuite, ce téléphone crée le seul mouvement du compte, avec son signe et l'identifiant que l'autre lui donne. Seul un compte joint, ou qui l'a été (ses personnes restent), crée un tel mouvement.

### Désaccords

- Même champ changé des deux côtés, ou suppression contre modification : chacun garde sa valeur, le champ sort de la fusion, et l'utilisateur choisit. Le choix part à la synchro suivante ; deux choix contraires : le plus récent.
- Exceptions sans question : `materializedThrough` prend la date la plus tardive, et le décalage d'échéance suit le téléphone qui a la date la plus tardive.

### Banque

- `entry_reference` est unique et immuable pour un même compte, d'une session et d'un utilisateur à l'autre (documentation Enable Banking, lue le 2026-12-26). `transaction_id` peut changer à chaque lecture, et la référence de repli dépend de l'identifiant local du compte.
- Une opération liée transporte donc la référence, la date, le montant et le libellé brut de sa transaction. Deux opérations nouvelles, une de chaque côté, n'en font qu'une si référence et montant sont égaux, sinon si date, montant et libellé brut le sont, une pour une.
- Ce repli sur date, montant et libellé ne vaut que si l'une des deux références n'est **pas** une `entry_reference` : deux achats identiques le même jour se disent pareil, et un doublon visible vaut mieux qu'une opération perdue. La base retient la provenance de chaque ligne (`is_entry_reference`), et `bank` la transporte ; inconnue (ligne d'avant la v15), une référence `budget-fallback:` n'en est pas une, les autres sont traitées comme telles.
- De même, une opération connue des deux, dont le lien bancaire est nouveau d'un côté, absorbe celle que l'autre téléphone a créée depuis cette transaction : l'opération connue reste, avec la catégorie et la personne qui lui manquent. Un mouvement dont l'autre compte est sur le téléphone n'est pas absorbé (l'absorber orphelinerait l'autre mouvement) : il reste deux opérations, à corriger à la main.

### Réseau

- Copie de `nook_link` (TLS épinglé, association par QR code et code à comparer, mDNS) dans `lib/data/link/`, sans l'envoi de fichiers et de textes. Une dépendance vers le dépôt voisin casserait la CI. Port et nom de service propres à Budget : les deux apps cohabitent sur un téléphone.

## Conséquences

- L'état convenu double la place prise par le compte joint dans la base : négligeable.
- Une opération créée puis supprimée des deux côtés de façon différente avant toute synchro (échéance créée sur les deux, supprimée sur un) réapparaît : accepté.
- Deux versions de l'app dont le format d'état diffère ne se synchronisent pas : l'écran demande la mise à jour.

## Écarté

- **Reprendre le moteur de Nook** (HLC, journal, sessions, renvois) : fait pour de nombreuses collections génériques, il demanderait de journaliser toutes les écritures de Budget.
- **Un CRDT** : fusions silencieuses sur des montants.
- **Un serveur** : contraire à l'ADR 0005.
