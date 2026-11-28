# Conformité à la maquette : icône réglages, en-tête Statistiques, palettes

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Conformité à la maquette : en-têtes et palettes)

## À faire

- `lib/ui/widgets/round_icon_button.dart` : bouton rond 48 dp (icône, couleur de fond, tooltip, `Semantics` bouton, `onTap`). Remplace `_RoundButton` (accueil) et `_RoundBack` (Comptes).
- Accueil : bouton réglages en `Icons.tune_rounded` sur `a3` (`Key('home.settings')`) ; bouton synchro (`Key('home.sync')`) qui sélectionne l'onglet Synchro.
- Statistiques : en-tête de la maquette (bande `ink`, retour `Key('stats.back')` vers l'onglet Accueil, texte « <filtre> · <mois court> », bouton réglages `Key('stats.settings')`), puis la feuille claire arrondie (rayon 32) avec poignée et titre. Le contenu des onglets ne change pas.
- Réglages, palettes : grille 2 colonnes de cartes blanches (rayon 20), 4 pastilles de 24 dp (`a1`, `a2`, `a3`, `accent`) puis le nom ; sélection = bordure `ink` 2 px. `Key('settings.palette.<id>')` et `Semantics(selected:)` conservés.
- Vérifier visuellement contre la maquette (`?screen=settings`, `?screen=stats`, accueil), palettes Pastel et Océan.

## Critères d'acceptation

- [ ] L'accueil montre l'icône curseurs, pas l'engrenage ; elle ouvre Réglages.
- [ ] Le bouton synchro de l'accueil ouvre l'onglet Synchro.
- [ ] Statistiques : le retour ramène à l'accueil ; le bouton réglages ouvre Réglages ; le texte d'en-tête suit le filtre de compte (« Tous les comptes · nov. 2026 », « Compte joint · nov. 2026 »).
- [ ] Chaque carte de palette montre ses 4 couleurs et son nom ; la palette active a la bordure ; en choisir une autre change le thème (test R01 inchangé).
- [ ] Chaque bouton rond a un tooltip et une cible d'au moins 48 dp.
- [ ] E2E : depuis Statistiques, ouvrir Réglages par l'en-tête et choisir la palette Océan.
