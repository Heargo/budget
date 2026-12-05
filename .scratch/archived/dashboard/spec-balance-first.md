# Accueil : le solde d'abord

Status: ready-for-agent (2026-12-04)

Retour d'usage : à l'ouverture, on veut savoir ce qui reste sur le compte, pas la prévision de dépenses du mois. Maquette : `docs/product/maquette/index.html` (accueil, `?screen=dash` par défaut), qui fait foi pour la structure, les textes et les tailles. L'accueil livré par D01 (`.scratch/archived/dashboard/spec.md`) reste valable pour tout ce qui n'est pas cité ici : période, filtre de comptes, dernières opérations, badges de source.

## Décisions

- **Carte principale** : en gros (38 px, gras), « Reste sur les comptes » avec le filtre Tous (somme de **tous** les comptes, épargne comprise), « Reste sur le <compte> » avec un compte choisi : le solde de l'app de ce(s) compte(s). En petit en bas : « Dépensé en <période> », le montant (20 px) et « sur <budget> de budget », avec l'anneau du pourcentage du budget à droite (68 px, trait 10/88).
- **Supprimé** : la prévision de fin de mois et sa pastille d'état dans la carte, la ligne « Solde des comptes » masquée par défaut (œil) et son état de visibilité (`balance_visibility.dart`, remise à masqué en arrière-plan).
- **Carrousel** : la carte principale, puis **Par catégorie**, puis **Solde prévu**, l'une à côté de l'autre en pleine largeur, accrochées au glissement horizontal (`PageView` ou équivalent), toutes de la même hauteur. Trois points sous le carrousel montrent la carte affichée ; les toucher y mène.
- **Par catégorie** (2ᵉ carte) : titre et « Tout voir » (onglet Catégories des statistiques, comme avant), les 4 premières catégories du filtre et de la période en lignes compactes : rond d'icône sur la couleur de la catégorie, nom, montant, barre fine de la part du budget. Plus de grille de tuiles sous la carte principale.
- **Solde prévu** (3ᵉ carte) : la courbe de 30 jours de la carte des Comptes en compact (hauteur réduite, sans légende ni interrupteur), touchable comme elle (« 30 nov. · 1 853,58 € · Assurance auto −54,20 € »), « Dans 30 jours » et « Point bas · <date> », lien « 30 jours · détail » vers Comptes. Elle suit le filtre de l'accueil : un compte, ou la **somme de tous les comptes** pour Tous. L'interrupteur « dépenses variables » des Comptes s'y applique. La carte des Comptes ne change pas.
- **Ordre de la page** : en-tête, titre, filtre de comptes, carrousel et ses points, Dernières opérations, puis **À venir ce mois** tout en bas.
