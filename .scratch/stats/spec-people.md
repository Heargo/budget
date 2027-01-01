# Spec : statistiques par personne (T)

Status: ready-for-agent
Date: 2027-01-01

Maquette validée le 2027-01-01, dans `docs/product/maquette/index.html` : `?screen=stats&tab=who`, et `&who=none` quand aucune dépense du mois n'est attribuée.

## But

Voir combien chaque personne a dépensé sur le compte joint, d'après « Fait par » (`.scratch/archived/joint-account/spec.md`).

## L'onglet

- Statistiques › **Personnes**, entre Catégories et Épargne. Il n'existe que s'il y a au moins un compte joint. Si le dernier compte joint cesse de l'être pendant que l'onglet est choisi, l'écran revient sur Évolution.
- Il ne montre qu'un compte joint. Le bouton de l'en-tête affiche son nom ; la feuille, titrée « Compte joint affiché », ne liste que les comptes joints. Ce choix est propre à l'onglet : le filtre partagé avec l'accueil n'est ni lu ni modifié. Par défaut : le premier compte joint dans l'ordre des comptes.

## Ce qui est compté

- Les dépenses au sens des autres onglets (`expenseCents`) : ni revenus, ni virements. Pour un même compte et un même mois, Sam + Léa + À préciser = le total de Tendance.
- Trois parts : « Moi », l'autre, et **À préciser**. Une opération sans personne, ou dont la personne n'est pas l'une des deux du compte, est À préciser. On ne la devine jamais et on ne la répartit pas.

## Contenu

1. **Dépenses par personne** : mois choisi (« · en cours » pour le mois courant), total, puis une ligne par personne, « Moi » en premier : pastille, prénom, pourcentage du total, montant, barre. Les barres partagent la même échelle : la plus longue est la plus grande part. La ligne À préciser disparaît à zéro ; les deux personnes restent, même à 0,00 €.
2. **Qui a fait cette dépense ?** (« ces dépenses » au pluriel), dans la même carte, s'il y a des dépenses à préciser dans le mois choisi : les 3 plus récentes, chacune avec un bouton par personne. Toucher un prénom enregistre la personne, met les graphiques à jour et propose « Annuler ». Au-delà de 3, « Voir les N autres » déplie la liste.
3. **Mois par mois** : 6 mois, celui en cours compris ; par mois, les barres des deux personnes côte à côte, et celle d'À préciser si elle n'est pas nulle. Toucher un mois le choisit pour tout l'onglet.
4. **Par catégorie**, pour le mois choisi, de la plus grande à la plus petite : total, barre proportionnelle au total de la plus grande catégorie et découpée par personne, puis le montant de chacun. Les parts nulles ne sont pas affichées.
5. Une note rappelle d'où viennent les chiffres.

## Apparence

- Couleurs des pastilles existantes : `ink` pour « Moi », `accent` pour l'autre ; À préciser est hachuré gris, pastille « ? » en pointillés. Légende toujours présente, et montants écrits : la couleur ne porte jamais seule l'information.
- Prénom vide : « Moi » ou « L'autre », comme partout.

## Hors périmètre

- Calculer qui doit combien à qui.
- Filtrer les autres onglets ou la liste des opérations par personne.
