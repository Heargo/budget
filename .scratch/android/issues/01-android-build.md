# Build Android (APK release)

Status: ready-for-agent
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

- [ ] `just apk` produit un APK.
- [ ] `just lint` et `just test` passent toujours.
- [ ] (humain) L'APK s'installe et démarre sur le téléphone de l'utilisateur : à noter dans `## Comments` par l'utilisateur.
