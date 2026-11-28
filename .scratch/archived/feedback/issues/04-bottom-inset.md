# Marge de fin de page sous la barre de navigation

Status: resolved
Type: bug
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Fin de page)

## À faire

- Une seule source pour la marge basse des écrans à onglets (par ex. `navBarClearance(context)` dans `lib/ui/shell.dart` ou `lib/ui/widgets/`) : hauteur de la barre (68) + marge (16) + `MediaQuery.viewPadding.bottom` + 24.
- L'utiliser dans Accueil, Statistiques, Comptes, Régularisation (aujourd'hui `112` / `110` en dur, qui ignorent l'encart système Android).
- Vérifier Réglages et les feuilles du bas (`bottom_sheet_scaffold.dart`) avec un encart système : rien de masqué derrière la barre système.

## Critères d'acceptation

- [ ] Test widget avec `viewPadding.bottom = 48` : après défilement jusqu'en bas, le dernier élément de chaque écran à onglet est entièrement au-dessus de la barre de navigation.
- [ ] Sans encart (0), le rendu actuel est conservé à quelques pixels près.
- [ ] E2E : suite inchangée ; capture de Comptes défilé en bas.

## Baseline

`just test-summary` : All tests passed (420).

## Seams

- **Fonction publique de `lib/ui/`** `navBarClearance(BuildContext)` (ou nom équivalent documenté) en test widget sous un `MediaQuery` à `viewPadding.bottom` 0 et 48 : vaut 68 + 16 + encart + 24. Attrape une formule fausse ; rate son usage dans les écrans.
- **Écrans en test widget** (`pumpApp`, `DemoData`, `MediaQuery` à `viewPadding.bottom = 48`) : pour Accueil, Statistiques, Comptes et Régularisation, après défilement jusqu'en bas, le bas du dernier élément visible est au-dessus du haut de la barre de navigation (`Key` documentée de la barre). Attrape les marges en dur ; rate le rendu réel d'Android.
- **E2E** : suite existante inchangée.

## Red

- Fichiers de test : `test/ui/nav_bar_clearance_test.dart`, `test/ui/bottom_inset_screens_test.dart`
- Lancer : `timeout 120 flutter test test/ui/nav_bar_clearance_test.dart test/ui/bottom_inset_screens_test.dart`
- Pour le green : `navBarClearance(BuildContext)` exportée par `lib/ui/shell.dart` (108 sans encart, 156 avec 48) ; poser `Key('shell.navBar')` sur le `Container` de 68 de hauteur de `_NavBar` (le test lit son haut avec `getTopLeft`). Les tests d'écran posent `view.padding` et `view.viewPadding` à 48 (dpr 1, vue 400x800) ; la barre est dans un `SafeArea`, donc son haut est à 800-16-48-68.
- En échec : 6 tests
  - `navBarClearance is 68 + 16 + 24 without system inset` — symbole `navBarClearance` absent (erreur de compilation du fichier)
  - `navBarClearance adds the system bottom inset` — idem
  - `Accueil / Statistiques / Comptes / Synchro: last item is above the nav bar with a 48 dp inset` (4 tests) — `Key('shell.navBar')` absente ; une fois la clé posée ils échouent tant que la marge reste 112 / 110 en dur

## Green

- Fichiers : `lib/ui/shell.dart`, `lib/ui/screens/{accounts/accounts_screen,dashboard/home_screen,stats/stats_screen,sync/sync_screen}.dart`
- Changement : `navBarClearance(context)` ajoutée dans `shell.dart` (68 + 16 + `viewPadding.bottom` + 24) et utilisée à la place des 112 / 110 en dur ; `Key('shell.navBar')` sur le `Container` de la barre. Dans Synchro, le libellé du bouton « Synchroniser » est dans un `Flexible` avec ellipsis (débordement de 52 px en vue étroite 400x800 révélé par le test). Réglages et feuilles du bas utilisent déjà `SafeArea` : inchangés.
- Suite : 426 réussis / 0 échoué (baseline 420 + 6 nouveaux) ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Answer

`navBarClearance(context)` (`lib/ui/shell.dart`) = 68 + 16 + `viewPadding.bottom` + 24, utilisée par Accueil, Statistiques, Comptes et Synchro à la place des 112 / 110 en dur ; `Key('shell.navBar')` sur la barre. Synchro : libellé du bouton « Synchroniser » en `Flexible` + ellipsis (débordement révélé par le test en vue étroite). Réglages et feuilles du bas utilisent déjà `SafeArea`. Vérifié : 6 nouveaux tests (formule ; dernier élément au-dessus de la barre avec un encart de 48 dp sur les 4 écrans), `just test-summary` 426 verts, lint propre, `just e2e-summary` 21 verts.
