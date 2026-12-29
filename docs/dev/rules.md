# budget : règles

budget est une app Android de gestion de budget, écrite en Flutter : saisie des dépenses, revenus et virements par catégorie, plusieurs comptes, un tableau de bord centré sur les dépenses du mois, des statistiques, la prévision des dépenses du mois et du solde de chaque compte, et une synchro avec la banque à l'ouverture de l'app via l'API Enable Banking (open banking, offre gratuite), suivie d'une régularisation des saisies manuelles. Tout tourne sur le téléphone : pas de serveur à nous, pas de compte, pas d'IA. Un compte joint peut être partagé avec un second téléphone, de l'un à l'autre sur le même Wi-Fi (`docs/adr/0008-synchro-du-compte-joint.md`). Les prévisions sont calculées de façon déterministe (`docs/adr/0006-previsions-deterministes.md`). Le cadrage est dans `docs/product/BRAINSTORM.md` ; l'UX validée est la maquette interactive (lien dans le BRAINSTORM).

Langues : le code, les identifiants et les messages de commit sont en anglais ; les specs, tickets et docs internes en français ; l'UI est en français et en anglais.

## Structure

```
lib/
  main.dart                 point d'entrée : composition root (ProviderScope + overrides)
  domain/                   Dart pur, sans Flutter ni I/O
    money.dart              Money (centimes, int), formatage
    model/                  Account, Category, Transaction, Recurrence, ScheduledPayment…
    recurrence/             génération d'échéances
    forecast/               prévision du mois, saisonnalité, solde prévu
    reconciliation/         rapprochement banque ↔ saisies, règles apprises
    sharing/                état partagé, fusion, réunion des historiques, frontières PhoneLink et QrScanner
    stats/                  agrégations affichées (cumul, par catégorie, tendance)
  data/                     I/O : base Drift (SQLite), dépôts, client Enable Banking, stockage sécurisé
    db/                     schéma Drift et DAOs
    repositories/           implémentations des interfaces de dépôt
    banking/                client Enable Banking (HTTP + JWT), mapping vers le domaine
    link/                   lien entre les deux téléphones (TLS épinglé, mDNS, scanner de QR code)
    secure/                 clé de signature Keystore (platform channel) et secrets (flutter_secure_storage)
  application/              cas d'usage et providers Riverpod (état de l'app)
  ui/
    theme/                  palettes, tokens, ThemeExtension
    widgets/                composants partagés (cartes, pastilles, nav, feuilles)
    screens/<écran>/        dashboard, add, accounts, stats, sync, settings, joint
  l10n/                     app_fr.arb, app_en.arb
test/                       tests unitaires et widget, miroir de lib/
  fixtures/                 jeux de données de test (DemoData, transactions bancaires simulées)
tool/                       outils du dépôt (version.dart, captures de la fiche)
store/                      fiche Play Store : textes, captures, images
integration_test/           tests E2E (app complète, Linux desktop sous Xvfb)
docs/
  adr/                      décisions d'architecture
  dev/                      règles (ce fichier), workflow, publication (release.md)
  product/                  BRAINSTORM.md
```

## Couches

Le flux va dans un seul sens : **data → domaine → application → UI**, l'application orchestrant les deux premiers.

| Couche      | Où                 | Fait                                                                                                                                 | Peut utiliser                          |
| ----------- | ------------------ | ------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------- |
| Domaine     | `lib/domain/`      | Types et règles métier, fonctions pures : récurrences, prévisions, saisonnalité, rapprochement, agrégations. Aucune date « maintenant » : elle est passée en paramètre. | `dart:core`, `collection`, `meta`, `intl` |
| Données     | `lib/data/`        | Lire et écrire : Drift, HTTP Enable Banking, secrets. Mappe vers les types du domaine. Aucune règle métier.                          | domaine, drift, http, secure storage   |
| Application | `lib/application/` | Cas d'usage (`addTransaction`, `runSync`, `resolveReconciliation`…) et providers Riverpod qui exposent l'état à l'UI.              | domaine, interfaces de dépôt, `Clock`  |
| UI          | `lib/ui/`          | Afficher et interagir. Ne recalcule jamais ce que le domaine calcule : elle lit des providers.                                     | application (providers), thème, l10n   |

- `lib/domain/` n'importe jamais `package:flutter`, `drift`, `http` ni `lib/data/` : c'est vérifié par `test/architecture_test.dart`. Une dépendance vers une couche du dessus est refusée en review.
- Les dépôts sont des interfaces (`abstract interface class`) déclarées dans `lib/domain/` ou `lib/application/`, implémentées dans `lib/data/`.
- Erreurs : exceptions typées (`sealed class BudgetError`) ; pas de `!` non justifié hors des tests.

## Modèle

- **Montants en centimes** (`Money`, `int`), jamais de `double` pour de l'argent (ADR 0002). Dépense négative, revenu positif ; un virement interne est une paire de mouvements opposés liés par `transferId` et n'entre jamais dans les dépenses.
- **Dates** : le domaine reçoit `today` en paramètre ; l'application lit un `Clock` injecté (provider `clockProvider`). Aucun `DateTime.now()` hors de `lib/main.dart` et du `Clock` système.
- **Ids** : UUID v4 générés par l'application ; les transactions bancaires gardent l'`entry_reference` (ou l'id de transaction) d'Enable Banking pour dédupliquer.
- **Catégorie** : type `expense` ou `income`, nom, icône (parmi un jeu fixe), couleur (`ColorRef` : index dans la palette courante, ou ARGB personnalisé), budget mensuel optionnel (`Money?`, saisi librement).
- **Récurrence** : `Recurrence { start, every: Interval(n, unit: day|week|month), end: never | until(date) | count(n) }`. Les fréquences de l'UI (hebdo, 2 semaines, mensuel, trimestriel, semestriel, annuel, tous les X) sont des raccourcis vers cette forme.
- **Source d'une transaction** : `manual`, `bank`, `matched` (saisie liée à une transaction bancaire).

## UI

- Flutter 3.50, Material 3 via le paquet `material_ui` (importer `package:material_ui/material_ui.dart`, jamais `package:flutter/material.dart`), thème maison qui reprend la maquette : fond gris clair, cartes noires et pastel, police Poppins (`google_fonts` désactivé au runtime : la police est embarquée dans `assets/fonts/`).
- **Palette modifiable en un seul endroit** : `lib/ui/theme/palettes.dart` déclare les palettes (Pastel, Océan, Sunset, Sauge) ; chacune fournit `bg`, `a1`, `a2`, `a3`, `accent`, `soft` et 16 couleurs de catégorie. L'UI lit les couleurs via `context.palette` (ThemeExtension), jamais en dur dans un écran.
- État : Riverpod (`flutter_riverpod`, providers codés à la main, sans génération). Un écran lit des providers ; toute logique non triviale (formatage d'un résumé, construction d'une série de graphique) est une fonction pure testée dans `lib/domain/` ou un `*_logic.dart` à côté de l'écran.
- Graphiques : `fl_chart` ; le donut, les anneaux simples et le cumul de l'onglet Évolution (`EvolutionChart`, lecture d'un jour au toucher) sont des `CustomPainter`.
- Cibles tactiles ≥ 48 dp ; chaque bouton icône a un `tooltip` ou un `Semantics(label:)`.
- Clés de widget (`Key('add.save')`) pour les éléments que pilotent les tests E2E quand le texte ne suffit pas.

## i18n

- `flutter gen-l10n` ; chaînes dans `lib/l10n/app_fr.arb` (modèle) et `app_en.arb`. Toute nouvelle clé va dans les deux fichiers dans le même changement. Jamais de texte affiché en dur.
- Langue : celle du système si `fr` ou `en`, sinon `fr`.
- Montants et dates formatés avec `intl` selon la langue (`1 842,30 €` en français).

## Données et sécurité

- Base Drift (SQLite) dans le dossier de l'app. Migrations versionnées, testées (`drift_dev` schema dumps).
- Clé privée Enable Banking : générée dans l'Android Keystore, non exportable, signature soumise à l'empreinte ou au code du téléphone ; aucun code n'y accède autrement que par `BankingKey.sign`. Id d'application et jetons de session dans `flutter_secure_storage`. Voir ADR 0004.
- Sauvegarde Android coupée (`allowBackup`, `dataExtractionRules`) : les données ne sortent que par les sauvegardes de l'app.
- Aucun secret ni fichier `.env`/`secrets.json`/`*.pem` dans git (`.gitignore`).
- Les logs n'affichent jamais un montant avec un libellé bancaire complet ni un jeton.

## Commandes

Les tâches passent par [`just`](https://github.com/casey/just). Flutter est attendu dans le `PATH` (ou dans `~/.local/share/flutter/bin`, que le `justfile` ajoute).

- `just setup` : `flutter pub get`, génération (`build_runner`, `gen-l10n`)
- `just gen` : régénère le code Drift et l10n
- `just run` : l'app sur Linux desktop (développement)
- `just test` : `flutter test` (unitaires + widget)
- `just test-summary` : la même chose réduite aux tests en échec (une ligne `FAIL <fichier>: <test>` chacun) et à la ligne de résumé ; sort en erreur si un test échoue. `just e2e-summary` fait de même pour l'E2E (`scripts/test-summary.awk`)
- `just e2e` / `just e2e-summary` : `flutter test integration_test -d linux` sous `xvfb-run`, `WAYLAND_DISPLAY` retiré et `GDK_BACKEND=x11`
- `just lint` : `dart format --set-exit-if-changed lib test integration_test tool` et `flutter analyze --fatal-infos`
- `just version` : sur `develop` et arbre propre seulement, récupère `main`, calcule la version depuis les titres des commits, l'écrit dans `pubspec.yaml`, avec le numéro de build (`+N`), et dans `appVersion` (sans lui), et commite `chore: version X.Y.Z` ; à lancer avant la PR `develop` → `main` (ADR 0009)
- `just version-check [--base <réf>] [--no-fetch]` : contrôle la version, le numéro de build, `appVersion` et, à partir de la 1.0.0, les titres, sans rien écrire
- `just apk` : APK release obfusqué, copié en `build/app/outputs/flutter-apk/budget-release-<AAAAMMJJ>.apk` (date du jour). Signé par la clé de release ; sans clé configurée, signé avec la clé debug et un avertissement Gradle.
- `just store-shots` : captures de la fiche Play Store (`store/<langue>/`), avec les données de démo ; à refaire quand un écran montré change. Fiche et formulaires : [play-store.md](play-store.md), limites vérifiées par `test/store_listing_test.dart`.
- `just aab` : AAB release obfusqué pour le Play Store, copié en `build/app/outputs/bundle/release/budget-release-<version>-<numéro>.aab`. Sans clé de release, Gradle échoue avant de compiler (toute tâche de bundle release).
- Symboles d'obscurcissement : `build/symbols/<version>-<commit>/`, à garder pour lire une trace de cette version.
- Numéro de build (`versionCode`) : le nombre après le `+` du pubspec, un de plus que le plus grand des tags `vX.Y.Z`. Entre deux tags, tous les APK ont le même : ils s'installent l'un sur l'autre.
- Clé de release : `android/key.properties` (gitignoré ; `storeFile`, `storePassword`, `keyAlias`, `keyPassword`), sinon `BUDGET_KEYSTORE`, `BUDGET_KEYSTORE_PASSWORD`, `BUDGET_KEY_ALIAS`, `BUDGET_KEY_PASSWORD`. Une configuration incomplète fait échouer le build release. Keystore hors dépôt (procédure `keytool` dans `README.md`).
- Identifiants : `fr.heargo.budget` en release, `fr.heargo.budget.debug` (« Budget debug ») en debug, installés côte à côte ; le `namespace` Kotlin reste `dev.budget.budget`. **Le retour de la banque n'est pas pris en charge en debug** : la page `docs/bank-callback/` n'ouvre jamais l'app debug, et son `state` (`fr.heargo.budget.debug.…`) n'ouvre pas l'app de release.
- Dépendance système (Linux desktop, E2E et build) : `libsecret-1-dev` (`apt install libsecret-1-dev`), requis par `flutter_secure_storage_linux`.
- Chaîne Android (une fois par machine) : `yay -S android-studio`, assistant de premier lancement en mode Standard (SDK dans `~/Android/Sdk`, JDK embarqué), puis SDK Manager → SDK Tools → « Android SDK Command-line Tools », puis `flutter doctor --android-licenses`. Gradle télécharge le NDK et la plateforme au premier build.
- Icône : sources vectorielles `assets/icon/logo.svg` (icône complète) et `logo_foreground.svg` (calque de l'icône adaptative), exportées en `icon.png` et `icon_foreground.png` (`rsvg-convert -w 1024 -h 1024`), puis `dart run flutter_launcher_icons` régénère les icônes Android.

## CI

- `.github/workflows/check.yml`, sur chaque PR vers `develop` ou `main` : lint, tests unitaires et widget, E2E, `actionlint` ; vers `main`, aussi `just version-check` sur le commit de tête de la PR. Tout doit passer avant de fusionner.
- La version de Flutter de la CI est écrite dans `.github/actions/setup/action.yml` seulement ; la changer avec celle de la machine.
- Dépôt public : jamais de `pull_request_target`, aucun secret dans `check.yml`, `permissions: contents: read` par défaut, actions tierces épinglées par SHA avec leur version en commentaire (`test/github_workflows_test.dart`). Dependabot propose les nouvelles versions chaque semaine, sur `develop`.
- `.github/workflows/release.yml` : un tag `vX.Y.Z` sur `main` construit l'AAB signé, à télécharger et à envoyer à la main dans la Play Console ([release.md](release.md)).
- `.github/workflows/apk.yml` : APK signé debug, à la demande, publié en pré-release.

## Tests

- **Domaine** : `test/domain/**`, tests Dart purs, valeurs attendues en littéraux. Aucune horloge réelle : `today` est passé.
- **Données** : Drift en mémoire (`NativeDatabase.memory()`) ; le client Enable Banking avec `MockClient` de `package:http/testing.dart` et des réponses JSON enregistrées dans `test/fixtures/enable_banking/`.
- **Application** : `ProviderContainer` avec overrides (base en mémoire, `Clock` fixe).
- **Widget** : `testWidgets` avec `pumpApp(tester, overrides: …)` (`test/helpers/pump_app.dart` : thème, l10n FR, base en mémoire chargée avec `DemoData`, `Clock` fixe au 2026-11-27).
- **E2E** : `integration_test/*_test.dart`, l'app complète (`app.main` avec overrides de test), sur Linux desktop sous Xvfb. Un test par parcours principal de ticket d'UI ; on trouve les éléments par texte, par `Semantics` ou par `Key`, jamais par type de widget interne.
- **Workflows GitHub** : `test/github_workflows_test.dart` en vérifie les règles, pas l'exécution.
- **Outils** : `test/tool/**` ; les tests de la commande de version tournent dans un dépôt git temporaire, jamais dans celui-ci.
- **Frontières mockées** (et seulement elles) : HTTP vers Enable Banking (`MockClient`), stockage sécurisé, clé de signature Keystore et biométrie (fakes en mémoire), `Clock`, lancement du navigateur pour le consentement bancaire, sélecteur de fichiers du système (`FileGateway`, `FakeFileGateway`), dossier de sauvegarde automatique (`BackupDestination`, `FakeBackupDestination` : sélecteur de dossier et écriture par le Storage Access Framework). Lien avec le second téléphone (`PhoneLink` : `FakeNetwork` et `FakePhoneLink`, qui coupent avant ou après chaque message) et lecteur de QR code (`QrScanner`, `FakeQrScanner`). Le vrai transport (`lib/data/link/`) a ses propres tests, entre deux nœuds sur `127.0.0.1`. La base est toujours une vraie base Drift (en mémoire).
- Commandes d'un fichier : `flutter test test/<chemin>_test.dart`, `just e2e-file <fichier>` (jamais `flutter test integration_test` nu : sous Wayland, la fenêtre s'ouvre sur le bureau).
- Pas d'aléatoire ni d'horloge réelle dans le code testé ; les ids des données de test sont fixes.

## Conventions

- `dart format` formate ; `flutter analyze --fatal-infos` est bloquant (`analysis_options.yaml` : `flutter_lints` + règles strictes).
- Commits `<type>(<scope>)!: <résumé>` (feat, fix, refactor, test, docs, chore, build, ci, perf), scope et `!` facultatifs. `!` seulement quand la synchro du compte joint devient incompatible avec la version précédente. Ces titres donnent la version (ADR 0009).
- Jamais de secret commité.
