# Spec : compte joint (Y)

Status: ready-for-agent
Date: 2026-12-26

Maquettes validées le 2026-12-26, dans `docs/product/maquette/index.html` :

- qui fait l'opération : `?screen=accts` › crayon du compte joint, puis `?screen=ops` et la saisie sur le compte joint ;
- partage entre deux téléphones : `?screen=joint`, et `?screen=joint&share=on` ou `&share=offline` une fois partagé.

## But

1. Sur un compte joint, indiquer qui fait chaque opération.
2. Garder ce compte, et lui seul, à jour sur deux téléphones. Même principe que Nook : réseau local, sans serveur, chacun garde une copie complète.

## Qui fait l'opération

- Le mode se règle par compte, dans la feuille « Modifier le compte » : interrupteur « Compte joint ». Il s'appuie sur `AccountKind.joint`, qui existe déjà. Un compte est courant, joint ou d'épargne : activer l'un désactive l'autre.
- Deux personnes par compte joint, avec un prénom modifiable chacune. Prénom vide : « Moi » ou « L'autre ».
- Une personne a un identifiant stable. « Moi » est une information propre à chaque téléphone : après le partage, la même personne est « Moi » chez elle et « L'autre » en face.
- Une opération et un paiement programmé portent l'identifiant de la personne, ou rien.
- Saisie : « Fait par » s'affiche sous le montant dès que le compte est joint (pour un virement, dès que l'un des deux comptes l'est). « Moi » est présélectionné.
- Une opération sans personne (créée depuis la banque, importée, ou antérieure au mode) affiche « à préciser » dans sa fiche, et aucune pastille dans les listes. On ne devine jamais la personne.
- Une opération créée par un paiement programmé reprend sa personne.
- Listes : pastille avec l'initiale sur l'icône de la catégorie, noire pour « Moi », couleur d'accent pour l'autre.
- Changer la personne ne demande pas de déverrouiller une opération liée à la banque.
- Désactiver le mode masque « Fait par » et les pastilles sans effacer les personnes. C'est refusé tant que le compte est partagé.

## Partage entre deux téléphones

### Ce qui part, ce qui ne part pas

- Part : les opérations du compte joint (date, montant, libellé, personne, catégorie, référence bancaire), ses paiements programmés avec leur pause et leur décalage, et les réglages du compte : nom, solde d'ouverture, budget mensuel, les deux personnes.
- Ne part jamais : les autres comptes et leurs opérations, les budgets par catégorie, les règles apprises, les habitudes annuelles, l'historique brut de la banque, l'accès Enable Banking, les réglages de l'app. La couleur et la position du compte restent propres à chaque téléphone.
- **Virement avec un compte non partagé** : seul le mouvement du compte joint part, sans le nom ni l'identifiant de l'autre compte. Un libellé par défaut (« Virement → Livret A ») contient ce nom : il est remplacé par « Virement ». En face, le montant, la date et la suppression sont verrouillés : seul le téléphone qui a les deux comptes peut les changer. Même règle pour un virement programmé.
- **Catégories** : une opération part avec le nom, le type, l'icône et la couleur de sa catégorie. À l'arrivée, on prend la catégorie déjà associée, sinon celle du même type et du même nom (sans tenir compte des accents ni de la casse), sinon on la crée. Renommer une catégorie reste local.

### Associer les téléphones

- Un seul autre téléphone et un seul compte joint partagé à la fois.
- L'un affiche un QR code, l'autre le scanne, puis tous deux comparent un code à 6 chiffres. Rien n'est échangé avant la confirmation des deux côtés.
- Le téléphone qui a scanné choisit où mettre le compte : le réunir avec un compte existant ou en créer un. Un résumé donne le nombre d'opérations réunies, reçues et envoyées avant de confirmer.
- **Réunir deux historiques**, une seule fois, à l'association : même référence bancaire, sinon même date et même montant. Une opération en absorbe au plus une de l'autre téléphone : deux cafés identiques saisis du même côté restent deux. Les réglages du compte viennent du téléphone qui a affiché le QR code.

### Quand

- Au lancement, après chaque modification du compte joint et à la demande, si Budget est ouvert et déverrouillé sur les deux téléphones et qu'ils sont sur le même Wi-Fi. Jamais en arrière-plan, comme la synchro bancaire (ADR 0005).
- Autre téléphone introuvable : rien n'est perdu, les changements partent à la synchro suivante. L'écran le dit et compte les modifications en attente.

### Fusion

Le mécanisme est dans l'ADR 0008. Ce que voit l'utilisateur :

- deux champs différents changés de chaque côté fusionnent seuls ;
- même champ changé des deux côtés, ou opération supprimée d'un côté et modifiée de l'autre : l'utilisateur choisit une version, rien n'est présélectionné, et le choix vaut pour les deux téléphones. En attendant, chacun garde la sienne ;
- une coupure à n'importe quel moment ne laisse ni doublon, ni perte, ni fausse question.

Propre à Budget :

- **Même transaction bancaire des deux côtés** : si les deux téléphones sont reliés à la banque, deux opérations de même référence n'en font qu'une. Une saisie l'emporte sur une opération créée par la banque ; à égalité, le plus petit identifiant. À l'arrivée d'une opération qui porte une référence, la transaction bancaire locale correspondante est marquée traitée.
- **Même échéance créée des deux côtés** : l'identifiant d'une opération issue d'un paiement programmé partagé se déduit du paiement et de la date d'échéance d'origine. Les deux téléphones créent donc la même opération.
- Le solde n'est pas échangé : il se recalcule depuis le solde d'ouverture et les opérations.

### Arrêter, restaurer

- Arrêter le partage : chaque téléphone garde sa copie, plus rien ne passe. L'autre est prévenu tout de suite s'il est joignable ; sinon il voit « introuvable » et peut arrêter de son côté.
- Restaurer une sauvegarde arrête le partage : sinon, d'anciennes données reviendraient chez l'autre. Le dialogue de restauration le dit. La sauvegarde contient les personnes, jamais la clé ni l'association.
- Deux versions de l'app qui ne se comprennent pas : la synchro se met en pause et l'écran demande la mise à jour.

### Sécurité

- TLS avec certificat épinglé à l'association, comme `nook_link`. Clé privée du téléphone dans `flutter_secure_storage`.
- Le serveur local n'écoute que quand l'app est ouverte, déverrouillée, et qu'un compte est partagé ou en cours d'association.
- Tout message reçu est borné et validé avant d'avoir un effet. Le compte visé vient de l'association, jamais du message : un message ne peut pas atteindre un autre compte.
- Le journal de l'app ne note que des nombres, jamais un libellé ni un montant.

## Hors périmètre

- Plus de deux personnes ou de deux téléphones, la synchro hors du Wi-Fi commun, la synchro en arrière-plan.
- Partager une dépense en deux ou calculer qui doit combien à qui.
- Filtrer les opérations et les statistiques par personne. Depuis le 2027-01-01, l'onglet Statistiques › Personnes montre les dépenses de chacun : `.scratch/archived/stats/spec-people.md`.
