# Tests E2E

Tests `integration_test` : l'app complète, sur la cible **Linux desktop**, sous **Xvfb** (ADR 0003).

- Toute la suite : `just e2e` (ou `just e2e-summary` pour la ligne de résultat).
- Un fichier : `just e2e-file <fichier>` (Xvfb, X11 forcé : aucune fenêtre ne s'ouvre sur le bureau, même sous Wayland).
- L'app démarre avec les mêmes overrides que les tests widget (base en mémoire + `DemoData`, `Clock` fixe au 2026-11-27, fakes des frontières) : voir `integration_test/helpers/` quand il existe.
- Un test par parcours principal de ticket d'UI ; trouver les éléments par texte, `Semantics` ou `Key`.
- Capture d'un écran : `just shot <fichier>` écrit `build/shots/<nom>.png` (via `binding.takeScreenshot`, fichier par fichier).
