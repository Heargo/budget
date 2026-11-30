# Spec : conformité à la maquette (C)

Status: ready-for-agent
Date: 2026-11-29

Maquette : `docs/product/maquette/index.html`. Blocs : `FEUILLE : PÉRIODE`, `RÉGLAGES` (Catégories), `BUDGET`, `SYNCHRO / RÉGULARISATION`, `STATS`.

## But

Retour : « il faut faire une passe pour que l'app respecte la maquette sur : la page Budget mensuel, la liste des catégories dans les paramètres, la page Régularisation, les statistiques, la feuille Période affichée. »

## Méthode

Captures de l'app (test E2E temporaire, `DemoData`, 390 dp de large, 2026-11-29) comparées à la maquette au même format. Un ticket par écran ; chacun liste les écarts constatés. Règles communes :

- La maquette fait foi pour la structure, les textes, les tailles et les couleurs. Le comportement déjà livré et décidé dans un spec reste : par exemple « Réorganiser » des catégories (G11), absent de la maquette, est gardé.
- Couleurs : celles de la palette (`p.bg`, `p.card`, `p.a1..a3`, `p.soft`, `p.accent`, `ink`, `textSecondary` `#66666E`, `line` `#EFEFF2`, `outline` `#D5D5DB`). Pas de couleur Material par défaut (teinte de surface des feuilles, etc.).
- Icônes de catégorie : celles de l'app (I01), comme partout ailleurs ; seul leur conteneur suit la maquette.
- Textes fr / en par l'l10n ; clés et textes existants gardés quand c'est possible, pour ne pas casser les tests.
- Vérification de fin : capture de l'écran (`just shot`, ou E2E temporaire) comparée à la maquette, palettes Pastel et Océan.

## Graphique Évolution (C06), 2026-11-29

Retour : « Pour le graphique d'évolution, la différence entre les différentes courbes n'est pas claire, c'est difficile de les différencier. » Proposition faite dans la maquette et validée :

- carte blanche (au lieu de `a1`) pour que les couleurs ressortent ;
- une couleur par série : Ce mois et Projection en `ink` (plein / pointillé), Moy. 3 mois en orange `#D9731F`, N−1 en `accent`, Budget en tirets rouges `#B42318` ;
- légende en boutons qui mettent une série en avant (les autres à 15 %) ;
- lecture d'un jour au toucher : ligne verticale, points, bulle des valeurs.

Les courbes restent proches quand les mois se ressemblent : la lecture d'un jour et la mise en avant servent à les départager.

## Palettes (C07), 2026-11-29

Retour : « Une mise à jour légèrement plus vibrante des palettes (en gardant le côté pastel) et plus de couleurs pré-sélectionnables au sein d'une palette, pour les catégories et les comptes. » Deux niveaux comparés (A « douce + », B « vive ») : **A** est retenue.

- Même teintes par palette ; couleurs principales en HSL saturation 62 %, luminosité 88 % ; fond `bg` légèrement teinté ; accent plus saturé.
- 16 couleurs de catégorie et de compte par palette : les 8 actuelles (même ordre) + bleu ciel, orchidée, corail, vert d'eau, bleu-violet, citron vert, rose et un gris coloré.
- Les accents de Sunset et Sauge restent sous 4,5:1 sur blanc : ils ne portent jamais de texte (anneau, repères), comme aujourd'hui.
