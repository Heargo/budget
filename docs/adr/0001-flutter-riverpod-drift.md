# 0001 Flutter, Riverpod et Drift

Status: accepted (2026-11-27)

L'app est en **Flutter** (demande de l'utilisateur), cible Android. L'état passe par **Riverpod** (providers écrits à la main, sans génération de code) : testable avec `ProviderContainer` et des overrides, sans contexte de widget. Les données sont dans **SQLite via Drift** : requêtes typées, flux réactifs, migrations testables, base en mémoire pour les tests.

Conséquences : un seul langage (Dart) ; `build_runner` pour Drift ; le domaine reste du Dart pur, testable sans Flutter.
