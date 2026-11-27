# Bootstrap du projet Flutter

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: oui (écran vide)

Spec: `../spec.md`

## À faire

- `flutter create` (plateformes `android`, `linux`), package `budget`, org `dev.budget` ; nettoyer le compteur d'exemple.
- `pubspec.yaml` avec les dépendances du spec ; `analysis_options.yaml` (`flutter_lints` + `strict-casts`, `strict-raw-types`, `prefer_const_constructors`…).
- l10n : `l10n.yaml`, `lib/l10n/app_fr.arb` (modèle) et `app_en.arb`, clé `appTitle` (« Budget »).
- `lib/main.dart` : `ProviderScope` + `BudgetApp` (MaterialApp avec l10n, locale FR par défaut) ; écran d'accueil provisoire qui affiche « Dépenses du mois ».
- `justfile` : `setup`, `gen`, `run`, `test`, `test-summary`, `e2e`, `e2e-summary`, `lint`, `apk` (voir `docs/dev/rules.md`). `test-summary` / `e2e-summary` n'impriment que la ligne de résultat (`All tests passed!` ou `Some tests failed`, avec les compteurs `+N -M`).
- `.gitignore` Flutter + `secrets.json`, `*.pem`, `.env`, `android/key.properties`, `*.jks`.
- `test/helpers/pump_app.dart` : `pumpApp(tester, {overrides, locale})` qui monte `BudgetApp` avec l10n.
- `test/architecture_test.dart` : échoue si un fichier de `lib/domain/` importe `package:flutter`, `package:drift`, `package:http` ou `lib/data/`.
- `integration_test/app_test.dart` (smoke) + `integration_test/README.md` (comment lancer, Xvfb, capture).
- `.claude/launch.json` : configuration `app` qui lance `just run`.

## Critères d'acceptation

- [ ] `just test-summary` passe (test widget : l'app affiche « Dépenses du mois » ; architecture : un faux import interdit serait détecté — test sur une liste de chemins).
- [ ] `just e2e-summary` passe : l'app complète démarre sous Xvfb et affiche « Dépenses du mois ».
- [ ] `just lint` est propre.
- [ ] Commit initial sur `develop`.
