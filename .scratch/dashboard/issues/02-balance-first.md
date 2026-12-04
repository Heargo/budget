# Accueil : solde en gros, carrousel Par catégorie, À venir en bas

Status: ready-for-agent
Type: task
Blocked by: D01
UI: oui

Spec : `../spec.md`. Maquette : accueil, carte principale puis glisser vers Par catégorie.

## À faire

- Carte principale : « Reste sur les comptes » / « Reste sur le <compte> » et le solde de l'app en gros (filtre Tous : tous les comptes, épargne comprise) ; en bas, dépensé de la période, « sur <budget> de budget » et l'anneau du budget à droite.
- Supprimer la prévision de fin de mois de la carte (et ce qui ne sert plus qu'à elle dans `monthSummaryProvider`), la ligne de solde masqué (`Key('home.balance')`) et `balance_visibility.dart` (provider, observateur d'arrière-plan, textes l10n devenus inutiles, tests associés).
- Carrousel horizontal accroché, cartes de même hauteur : carte principale, puis Par catégorie (4 premières catégories en lignes compactes, « Tout voir »). Points sous le carrousel, touchables. La place reste prévue pour une 3ᵉ carte (D03).
- « À venir ce mois » déplacé après « Dernières opérations », en bas de page.
- Clés documentées : `home.carousel`, `home.carousel.dot.<0|1|2>`, `home.remaining`, `home.spent`.

## Critères d'acceptation

- [ ] Démo au 27/11/2026, filtre Tous : la carte principale montre la somme des soldes de tous les comptes de `DemoData` (Livret A compris) et « 2 042,57 € » dépensés avec l'anneau du budget.
- [ ] Filtre Compte courant : « Reste sur le Compte courant » avec son solde, dépensé 1 732,27 €.
- [ ] Plus de « Prévision fin de mois » ni de solde masqué sur l'accueil.
- [ ] Glisser vers la gauche ⇒ Par catégorie : Logement, Courses, Restaurants, Transport (filtre Tous) ; le 2ᵉ point est actif ; toucher le 1ᵉʳ point revient à la carte principale.
- [ ] « À venir ce mois » (Assurance auto −54,20 €) est la dernière section de la page.
- [ ] E2E : glisser jusqu'à Par catégorie puis Tout voir ⇒ Statistiques, onglet Catégories.
