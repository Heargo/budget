# budget : tâches de développement (docs/dev/rules.md, Commandes)

export PATH := env_var('HOME') + "/.local/share/flutter/bin:" + env_var('PATH')

default:
    @just --list

# Dépendances et code généré
setup:
    flutter pub get
    just gen

# Régénère Drift (build_runner) et l10n
gen:
    flutter gen-l10n
    if grep -q "drift" pubspec.yaml && ls lib/data/db/*.dart >/dev/null 2>&1; then dart run build_runner build --delete-conflicting-outputs; fi
    if ls drift_schemas/*.json >/dev/null 2>&1; then dart run drift_dev schema generate drift_schemas/ test/data/generated_migrations/ && dart format test/data/generated_migrations; fi

# Fige le schéma Drift courant (à lancer à chaque bump de schemaVersion)
schema-dump:
    dart run drift_dev schema dump lib/data/db/database.dart drift_schemas/drift_schema_v$(grep -oP 'schemaVersion => \K\d+' lib/data/db/database.dart).json

# L'app sur Linux desktop, avec les données de démo
run:
    flutter run -d linux --dart-define=DEMO=true

# Tests unitaires et widget
test:
    flutter test

# Résultat des tests unitaires et widget : les tests en échec, puis la ligne de résumé
test-summary:
    #!/usr/bin/env bash
    set -o pipefail
    flutter test --reporter expanded 2>&1 | awk -v root="$PWD/" -f scripts/test-summary.awk

# Tests E2E (app complète, Linux desktop, Xvfb)
e2e:
    env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a flutter test integration_test -d linux

# Un fichier E2E (headless : Xvfb, X11 forcé même sous Wayland)
e2e-file file:
    env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a flutter test integration_test/{{file}}_test.dart -d linux

# Résultat des tests E2E : les tests en échec, puis la ligne de résumé
e2e-summary:
    #!/usr/bin/env bash
    set -o pipefail
    env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a flutter test integration_test -d linux --reporter expanded 2>&1 | awk -v root="$PWD/" -f scripts/test-summary.awk

# Capture d'écran d'un test E2E
shot file:
    env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a flutter test integration_test/{{file}}_test.dart -d linux --dart-define=SHOTS=true

# Format et analyse
lint:
    dart format --output=none --set-exit-if-changed lib test integration_test tool
    flutter analyze --fatal-infos

# Écrit la version calculée depuis les commits, +1 au numéro de build par tag, et la commite sur develop (ADR 0009)
version *args:
    dart run tool/version.dart {{args}}

# Contrôle la version et les titres de commits, sans rien écrire
version-check *args:
    dart run tool/version.dart --check {{args}}

# APK Android release (X01), copié en build/app/outputs/flutter-apk/budget-release-<AAAAMMJJ>.apk
apk:
    #!/usr/bin/env bash
    set -euo pipefail
    version=$(sed -nE 's/^version: *([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+).*/\1/p' pubspec.yaml)
    [ -n "$version" ] || { echo "pas de version X.Y.Z+N dans pubspec.yaml" >&2; exit 1; }
    flutter build apk --release --obfuscate --split-debug-info="build/symbols/$version-$(git rev-parse --short HEAD)"
    out=build/app/outputs/flutter-apk/budget-release-$(date +%Y%m%d).apk
    cp build/app/outputs/flutter-apk/app-release.apk "$out"
    echo "APK : $out"

# Captures de la fiche Play Store (store/), avec les données de démo
store-shots:
    flutter test tool/store_shots_test.dart
    magick mogrify -alpha off -define png:color-type=2 store/fr-FR/*.png store/en-US/*.png

# AAB signé pour le Play Store (clé de release obligatoire)
aab:
    #!/usr/bin/env bash
    set -euo pipefail
    version=$(sed -nE 's/^version: *([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+).*/\1/p' pubspec.yaml)
    [ -n "$version" ] || { echo "pas de version X.Y.Z+N dans pubspec.yaml" >&2; exit 1; }
    flutter build appbundle --release --obfuscate --split-debug-info="build/symbols/$version-$(git rev-parse --short HEAD)"
    out=build/app/outputs/bundle/release/budget-release-${version/+/-}.aab
    cp build/app/outputs/bundle/release/app-release.aab "$out"
    echo "AAB : $out"
