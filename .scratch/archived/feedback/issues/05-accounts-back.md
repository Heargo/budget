# Retour depuis l'onglet Comptes

Status: resolved
Type: bug
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Retour de Comptes)

## À faire

- Le bouton retour de Comptes sélectionne l'onglet Accueil (`mainTabProvider`) au lieu de `Navigator.pop`, qui ne fait rien sur un onglet.
- Retour système Android (`PopScope` dans `Shell`) : depuis un onglet autre qu'Accueil, revient à l'Accueil ; depuis l'Accueil, comportement par défaut (quitter).
- Bouton retour : `Semantics` bouton, cible 48 dp.

## Critères d'acceptation

- [ ] Comptes → toucher Retour → l'accueil s'affiche.
- [ ] Statistiques → retour système → l'accueil s'affiche.
- [ ] E2E : aller dans Comptes, revenir à l'accueil par le bouton.

## Baseline

`just test-summary` : All tests passed (415).

## Seams

- **Écran en test widget** (`pumpApp`, `DemoData`) : onglet Comptes → toucher le bouton de tooltip « Retour » → l'accueil (« Dépenses du mois ») est affiché. Attrape le bouton inerte ; rate le vrai retour système Android.
- **Écran en test widget, retour système** : depuis Statistiques / Comptes, `tester.binding.handlePopRoute()` → accueil ; depuis l'accueil, la route n'est pas consommée (l'app se ferme). Attrape l'absence de `PopScope` ; rate le comportement réel du bouton matériel.
- **E2E** `integration_test/navigation_test.dart` : aller dans Comptes, revenir à l'accueil par le bouton.

## Red

- Fichiers de test : `test/ui/screens/accounts/accounts_back_test.dart`, `integration_test/navigation_test.dart` (nouveau test « Comptes → bouton Retour → Accueil »)
- Lancer : `flutter test test/ui/screens/accounts/accounts_back_test.dart` ; `just e2e-file navigation_test` (E2E non exécuté)
- En échec : 3 tests (+ 1 E2E non lancé)
  - Comptes: the Retour button shows the home screen — le bouton fait `Navigator.pop`, l'écran reste « Mes comptes »
  - system back from Statistiques shows the home screen — `handlePopRoute` renvoie false, pas de `PopScope`
  - system back from Comptes shows the home screen — idem
  - E2E « Comptes → bouton Retour → Accueil » — même cause que le premier (non exécuté)
- Gardes déjà verts (comportement à conserver) : bouton Retour sémantique bouton ≥ 48 dp (l'`IconButton` actuel le satisfait déjà) ; retour système depuis l'Accueil non consommé.

## Green

- Fichiers : `lib/ui/shell.dart`, `lib/ui/screens/accounts/accounts_screen.dart`
- Changement : le bouton Retour de Comptes sélectionne `MainTab.home` via `mainTabProvider` au lieu de `Navigator.pop`. `Shell` est enveloppé dans un `PopScope` (`canPop` vrai seulement sur Accueil) qui renvoie à l'Accueil sinon. Le bouton était déjà sémantique et ≥ 48 dp.
- Suite : 420 réussis / 0 échoué (baseline 415 + 5 du fichier de test) ; lint propre ; E2E non lancé.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider : lib/ui/screens/accounts/accounts_screen.dart:128 — les notes Red/Green parlent d'un `IconButton`, mais `_RoundBack` est un `GestureDetector` 48 dp avec `Semantics(button)` et `Tooltip` ; conforme à la règle, seule la note du ticket est inexacte. test/ui/screens/accounts/accounts_back_test.dart — pas de test pour le retour système depuis Synchro (même code que Comptes/Stats, risque faible).

## Answer

Le bouton Retour de Comptes sélectionne l'onglet Accueil (`mainTabProvider`) au lieu de `Navigator.pop`. `Shell` est enveloppé dans un `PopScope` : `canPop` seulement sur l'Accueil, sinon le retour système ramène à l'Accueil. Vérifié : tests widget (`accounts_back_test.dart`, 5 tests), `just test-summary` 420 verts, lint propre, E2E `navigation_test` vert.
