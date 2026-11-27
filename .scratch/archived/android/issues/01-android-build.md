# Build Android (APK release)

Status: resolved
Type: task
Blocked by: Z03
UI: non

Spec: `../spec.md`

## À faire

- Outillage sans sudo : JDK 17 (Temurin) et Android SDK (cmdline-tools, platform-tools, build-tools, plateforme de la `compileSdk`) dans `~/.local/share/`, `flutter config --android-sdk`, licences acceptées ; documenté dans `docs/dev/rules.md` (Commandes).
- `applicationId` `dev.budget.app`, nom « Budget », icône (dérivée de la maquette, `flutter_launcher_icons`), `minSdk` 30 (Keystore lié à l'empreinte ou au code, ADR 0004).
- Signature release : `android/key.properties` + keystore hors dépôt (gitignorés), `just apk` produit `build/app/outputs/flutter-apk/app-release.apk` ; sans `key.properties`, signature debug avec un avertissement.
- `--obfuscate --split-debug-info=build/symbols`.

## Critères d'acceptation

- [x] `just apk` produit un APK.
- [x] `just lint` et `just test` passent toujours.
- [ ] (humain) L'APK s'installe et démarre sur le téléphone de l'utilisateur : à noter dans `## Comments` par l'utilisateur.

## Answer

- Outillage : Android Studio depuis l'AUR (SDK dans `~/Android/Sdk`, JDK embarqué), Command-line Tools via le SDK Manager, licences acceptées par l'utilisateur (`flutter doctor --android-licenses`). Choisi à la place d'une installation manuelle JDK + cmdline-tools, plus simple ; documenté dans `docs/dev/rules.md` (Commandes). Gradle a installé CMake 3.22.1 et le NDK au premier build.
- `applicationId` `dev.budget.app` (le `namespace` Kotlin reste `dev.budget.budget`), nom « Budget », `minSdk` 30.
- Icône : `assets/icon/icon.png` et `icon_foreground.png` (donut aux couleurs de la palette Pastel sur fond ink #141416, dessiné d'après les couleurs de la maquette, qui n'a pas d'icône), icône adaptative générée par `flutter_launcher_icons` 0.14.4.
- Signature : `android/key.properties` (gitignoré) → config `release` ; sans lui, clé debug et avertissement Gradle (`logger.warn`, visible avec `--info`).
- Build : `just apk` en 127 s (premier build), `app-release.apk` 57,1 Mo (arm64-v8a, armeabi-v7a, x86_64), `minSdkVersion` 30, `targetSdkVersion` 36, signé « Android Debug » faute de `key.properties`.
- Vérifié : `just lint` propre, `just test-summary` 343 passed.
- Reste (humain) : installer l'APK sur le téléphone et le noter ici. L'app release démarre sans `DemoData` (base vide).
