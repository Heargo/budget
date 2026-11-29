# URL de retour https et permission Internet

Status: resolved
Type: task
Blocked by: B06
UI: non

Spec: `../../archived/open-banking/spec.md` (`redirect_url`, repli https)

## Contexte

Enable Banking refuse le schéma custom à l'enregistrement de l'application (« URL "dev.budget.app://bank-callback" uses unsupported scheme »). Repli prévu par le spec : une page https statique (`docs/bank-callback/index.html`, servie par GitHub Pages depuis `docs/`) reçoit `?code=…&state=…` et renvoie le navigateur vers l'app par un lien `intent://bank-callback?…#Intent;scheme=dev.budget.app;package=dev.budget.app;end`.

Découvert en préparant ce ticket : le manifeste principal Android n'a pas la permission `INTERNET` (seulement les manifestes debug et profile) ; un APK release ne peut donc joindre aucune API.

## À faire

- Deux constantes distinctes dans `lib/domain/auth_browser.dart` : l'URL envoyée à Enable Banking (`redirect_url` de `POST /auth`) devient `https://heargo.github.io/budget/bank-callback/` ; le lien écouté par l'app reste `dev.budget.app://bank-callback` (filtre d'intention inchangé).
- `SystemAuthBrowser` écoute toujours le schéma custom ; le retour est accepté quel que soit le chemin exact (avec ou sans `/` final) tant que schéma et hôte correspondent.
- `android/app/src/main/AndroidManifest.xml` : `<uses-permission android:name="android.permission.INTERNET"/>`.
- Mettre à jour la décision `redirect_url` du spec archivé (`../../archived/open-banking/spec.md`).

## Critères d'acceptation

- [ ] `POST /auth` envoie `redirect_url` = `https://heargo.github.io/budget/bank-callback/`.
- [ ] Un retour `dev.budget.app://bank-callback?code=…&state=…` termine toujours la connexion (contrôle du `state` inchangé).
- [ ] Le manifeste principal déclare `android.permission.INTERNET`.
- [ ] (humain) Sur le téléphone : la page de retour rouvre l'app et la connexion aboutit (sandbox).

## Baseline

`just test-summary` : All tests passed! (1012 tests, après B06)

## Seams

1. **`EnableBankingClient` / `BankConnection` derrière `MockClient`** : le corps de `POST /auth` porte la `redirect_url` https ; un `FakeAuthBrowser` qui renvoie `dev.budget.app://bank-callback?code=…&state=…` termine la connexion. Attrape le changement de constante et la séparation des deux URL.
2. **Test de structure du manifeste** (lecture du fichier `android/app/src/main/AndroidManifest.xml` dans un test Dart) : la permission `INTERNET` est déclarée dans le manifeste principal, et le filtre d'intention `dev.budget.app` / `bank-callback` est toujours là. Attrape la régression ; rate le comportement Android réel.

## Red

- Fichiers de test : `test/android_manifest_test.dart` (nouveau), `test/application/bank_connection_test.dart`, `test/helpers/bank_connection_setup.dart` (adaptés)
- Lancer : `timeout 240 flutter test test/android_manifest_test.dart test/application/bank_connection_test.dart`
- En échec : 2 tests
  - `the main manifest declares the INTERNET permission` — la permission n'est pas dans le manifeste principal.
  - `list banks, consent, session, then link two bank accounts` — `redirect_url` envoyé est encore `dev.budget.app://bank-callback`, pas l'URL https.
- Adaptés : `FakeAuthBrowser` (helper) renvoie toujours le lien `dev.budget.app://bank-callback?code&state` au lieu de réutiliser le `redirect_url` envoyé (couvre le critère 2, déjà vert) ; `bank_connection_test.dart` attend l'URL https. `enable_banking_client_test.dart` passe `redirectUrl` en paramètre, inchangé. Test vert conservé : `the bank callback intent filter is still declared`.

## Green

- Fichiers : `lib/domain/auth_browser.dart`, `lib/data/banking/system_auth_browser.dart`, `android/app/src/main/AndroidManifest.xml`, `.scratch/archived/open-banking/spec.md`
- Changement : `bankRedirectUrl` devient l'URL https (envoyée à `POST /auth`), nouvelle constante `bankCallbackLink` (`dev.budget.app://bank-callback`) écoutée par `SystemAuthBrowser` (schéma + hôte, chemin ignoré) ; permission `INTERNET` ajoutée au manifeste principal ; décision `redirect_url` du spec archivé mise à jour.
- Suite : 1014 réussis / 0 échoué (baseline 1012) ; fichiers du ticket verts ; `just e2e-file connect_bank` vert ; lint propre.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - `android/app/src/main/AndroidManifest.xml:29` — commentaire périmé : cite `bankRedirectUrl` alors que le filtre correspond à `bankCallbackLink` — corriger le nom.
  - `lib/data/banking/system_auth_browser.dart` — la tolérance sur le chemin (avec ou sans `/`) n'a pas de test dédié (SystemAuthBrowser sans seam, `AppLinks` non injecté en test) ; le code ignore bien le chemin.
  - `.scratch/open-banking/` est non suivi : à inclure dans le commit (ticket archivé selon CLAUDE.md).

## Answer

- `lib/domain/auth_browser.dart` : `bankRedirectUrl` = `https://heargo.github.io/budget/bank-callback/` (envoyée à `POST /auth`, à déclarer dans les « Allowed redirect URLs ») ; `bankCallbackLink` = `dev.budget.app://bank-callback` (écouté par `SystemAuthBrowser`, schéma et hôte comparés, chemin ignoré).
- Page de retour `docs/bank-callback/index.html` (commit à part, GitHub Pages depuis `docs/`) : renvoie `?code&state` vers l'app par un lien `intent://` Android, bouton « Ouvrir Budget » en secours ; vérifiée dans Chromium (Pixel 7 émulé). Pages `docs/privacy/` et `docs/terms/` pour l'enregistrement en production.
- `AndroidManifest.xml` principal : permission `INTERNET` (manquait : l'APK release ne pouvait joindre aucune API).
- Spec archivé : décision `redirect_url` mise à jour.
- Vérifié : 1014 tests verts (baseline 1012), `just lint` propre, `just e2e-file connect_bank` vert (green). Review : ship.
- Reste humain : sur le téléphone, la page rouvre l'app et la connexion sandbox aboutit.
