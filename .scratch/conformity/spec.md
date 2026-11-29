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
