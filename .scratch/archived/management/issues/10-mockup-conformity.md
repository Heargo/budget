# Conformité à la maquette : icône réglages, en-tête Statistiques, palettes

Status: resolved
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

## Baseline

`just test-summary` : 724 tests, All tests passed!

## Seams

- **Widget `RoundIconButton` et écrans Accueil, Statistiques, Réglages en test widget** (`pumpApp`, `DemoData`) par les `Key` du ticket (`home.settings`, `home.sync`, `stats.back`, `stats.settings`, `settings.palette.<id>`), tooltips, `Semantics` et tailles (≥ 48 dp) : attrape l'icône curseurs, la navigation (Réglages, onglet Synchro, retour Accueil), le texte d'en-tête selon le filtre de compte, les 4 pastilles et la bordure de sélection ; rate le rendu au pixel (capture `just shot` à regarder).
- **E2E `integration_test/`** : depuis Statistiques, ouvrir Réglages par l'en-tête et choisir la palette Océan.

## Red

- Fichiers de test : `test/ui/widgets/round_icon_button_test.dart`, `test/ui/screens/dashboard/home_header_buttons_test.dart`, `test/ui/screens/stats/stats_header_test.dart`, `test/ui/screens/settings/palette_cards_test.dart`, `integration_test/mockup_conformity_test.dart`
- Lancer : `flutter test test/ui/widgets/round_icon_button_test.dart test/ui/screens/dashboard/home_header_buttons_test.dart test/ui/screens/stats/stats_header_test.dart test/ui/screens/settings/palette_cards_test.dart` puis `just e2e-file mockup_conformity`
- En échec : 14 tests (1 + 4 + 5 + 4) et 1 E2E
  - round_icon_button_test : RoundIconButton (48 dp, tooltip, Semantics bouton, onTap) — `lib/ui/widgets/round_icon_button.dart` n'existe pas (constructeur attendu : `icon`, `color`, `tooltip`, `onTap`)
  - home_header_buttons_test (4) : icône curseurs, ouverture Réglages, bouton synchro vers Synchro, 48 dp et Semantics — `Key('home.settings')` / `Key('home.sync')` absentes, engrenage encore affiché
  - stats_header_test (5) : texte « Tous les comptes · nov. 2026 », « Compte joint · nov. 2026 », retour vers l'accueil, réglages, tooltips et 48 dp — `stats.back` / `stats.settings` et en-tête absents
  - palette_cards_test (4) : 4 pastilles de 24 dp puis le nom, bordure ink 2 px sur la palette active, Semantics(selected), carte ≥ 48 dp — passent par `home.settings` (absente) et la carte actuelle n'a ni pastilles ni bordure
  - mockup_conformity_test (E2E) : Statistiques → `stats.settings` → palette Océan — en-tête Statistiques absent

## Green

- Fichiers : `lib/ui/widgets/round_icon_button.dart` (nouveau), `lib/ui/screens/dashboard/home_screen.dart`, `lib/ui/screens/stats/stats_screen.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/ui/screens/accounts/accounts_screen.dart`, `lib/ui/shell.dart`
- Changement : `RoundIconButton` (48 dp, tooltip, Semantics bouton) remplace `_RoundButton` et `_RoundBack`. Accueil : `home.settings` (icône curseurs) et `home.sync` (onglet Synchro via callback du shell). Statistiques : bande `ink` avec `stats.back`, texte « <nom du compte> · <mois court> » et `stats.settings` (callback du shell), puis feuille arrondie (rayon 32) avec poignée et titre. Réglages : grille 2 colonnes de cartes de palette (4 pastilles de 24 dp, nom, bordure `ink` 2 px si active). Dans `shell.dart`, `_BarButton` n'a plus de `label` Semantics (le Tooltip fournit déjà le libellé) : sinon `bySemanticsLabel('Synchro')` trouvait deux nœuds sur l'accueil.
- Suite : 738 réussis / 0 échoué (baseline 724 réussis) ; E2E `mockup_conformity` passe ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : vérification visuelle `just shot` contre la maquette non faite.

## Answer

- `RoundIconButton` (`lib/ui/widgets/round_icon_button.dart`, 48 dp, tooltip, `Semantics` bouton) remplace `_RoundButton` (accueil) et `_RoundBack` (Comptes).
- Accueil : réglages en icône curseurs (`home.settings`), bouton synchro (`home.sync`) qui sélectionne l'onglet Synchro par un callback du shell.
- Statistiques : bande `ink` avec retour (`stats.back`), « <compte> · <mois court> », réglages (`stats.settings`), puis feuille claire arrondie (rayon 32) avec poignée et titre.
- Réglages : grille 2 colonnes de cartes de palette, 4 pastilles de 24 dp puis le nom, bordure `ink` 2 px sur l'active.
- Décision : les boutons de la barre de navigation sont annoncés « <nom>, onglet » (`navTabSemantics`), pour distinguer l'onglet Synchro du bouton synchro de l'accueil sans retirer le libellé lu par TalkBack.
- Vérifié : 738 tests verts (baseline 724), `just lint` propre, `just e2e-file mockup_conformity`, captures Statistiques et Réglages (Océan) regardées à la largeur desktop.
