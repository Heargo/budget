# Journal de l'application

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: aucune (retour d'essai, 2026-11-29 : « quand je synchronise il ne se passe rien »)

## Contexte

Premier essai réel : « Synchroniser » ne fait rien de visible. Piste : `lib/ui/screens/sync/sync_screen.dart` n'attrape que `BudgetError` ; une `PlatformException` du canal Kotlin (Keystore, BiometricPrompt), une `MissingPluginException` ou un bug de parsing passent sans message. Il faut voir ce qui se passe sur le téléphone, sans jamais exposer de données sensibles.

## À faire

- **Journal** (`lib/application/` + `lib/data/`) : entrées `{horodatage, niveau (info, warning, error), catégorie (app, sync, bank, http, ui), message}` stockées dans une table Drift (migration `schemaVersion` 10, `just schema-dump`), plafonnée (les plus anciennes au-delà de 2 000 entrées sont supprimées). Le journal ne doit jamais faire échouer l'app (erreurs d'écriture avalées).
- **Aucune donnée sensible** :
  - les messages sont des gabarits écrits dans le code, avec seulement des comptages, statuts HTTP, durées, codes d'erreur (`error` de l'`ErrorResponse`, `code` des `PlatformException`) et noms de types d'exception ;
  - filet de sécurité appliqué à tout message avant écriture : masquage des JWT (`eyJ…`), `Bearer …`, UUID (session, `uid`, id d'application), IBAN, suites de 6 chiffres ou plus, montants décimaux, chaînes de requête (`?…`) ;
  - jamais : jeton, id de session, `uid`, id d'application, `code`/`state` du consentement, libellés, montants, noms de comptes, IBAN, clés ou certificats.
- **Ce qui est journalisé** : démarrage de l'app ; décision de la synchro au lancement (faite, ou sautée et pourquoi) ; début, fin (nombre importé, nombre rapproché, durée) et échec de chaque synchro ; chaque appel Enable Banking (méthode, chemin avec identifiants remplacés par `{id}`, statut, durée) ; erreurs Enable Banking typées ; erreurs du canal Keystore (code) ; étapes de la connexion d'une banque (lien de retour reçu ou non, `state` conforme ou non, sans les valeurs) ; erreurs Flutter et Dart non attrapées (`FlutterError.onError`, `PlatformDispatcher.instance.onError`).
- **« Synchroniser »** : attrape toute erreur (pas seulement `BudgetError`), la journalise, affiche un toast qui dit ce qui a échoué (authentification refusée, accès expiré, banque indisponible, erreur inattendue) ; en cas de succès, toast avec le nombre d'opérations importées.
- **Écran Réglages › Journal** (`Key('settings.log')`) : liste des entrées, les plus récentes en premier, niveau visible (couleur + libellé), horodatage ; « Exporter » (`Key('log.export')`) enregistre un seul fichier texte `budget-journal-<date>.txt` via `FileGateway.saveFile` ; « Effacer » (`Key('log.clear')`) avec confirmation. Libellés fr / en.

## Critères d'acceptation

- [ ] Un message contenant un JWT, un `Bearer`, un UUID, un IBAN ou `?code=…&state=…` est écrit masqué.
- [ ] Une synchro réussie sur réponses enregistrées journalise début, appels HTTP (chemins avec `{id}`, statuts) et fin avec le nombre importé ; le journal ne contient ni `uid`, ni id de session, ni libellé, ni montant des fixtures.
- [ ] « Synchroniser » avec une `PlatformException` de la clé → toast d'erreur et entrée `error` avec le code de l'exception.
- [ ] « Synchroniser » réussi → toast avec le nombre d'opérations importées.
- [ ] L'écran Journal liste les entrées ; « Exporter » écrit un seul fichier texte qui contient toutes les entrées ; « Effacer » vide le journal après confirmation.
- [ ] Au-delà de 2 000 entrées, les plus anciennes sont supprimées.
- [ ] E2E : provoquer une synchro en échec, ouvrir le Journal, voir l'erreur.

## Baseline

`just test-summary` : All tests passed! (1014 tests, après B07)

## Seams

1. **Journal + filet de sécurité** (fonction publique de masquage dans `lib/domain/` ; dépôt du journal sur Drift en mémoire, `Clock` fixe) : masquage de chaque motif sensible, gabarits intacts ; plafond de 2 000 entrées ; une écriture qui échoue ne lève pas. Attrape la confidentialité et la persistance ; rate ce qui est journalisé.
2. **Synchro et connexion journalisées** (`runSync`, `BankConnection` et `EnableBankingClient` dans un `ProviderContainer`, `MockClient` + fixtures, `FakeBankingKey`) : entrées attendues (début, appels HTTP avec `{id}`, fin, échec typé), et aucune valeur sensible des fixtures (`uid`, `session_id`, libellés, montants, `code`, `state`) dans tout le journal. Attrape le contenu réel du journal.
3. **Écrans en test widget** (`pumpApp`, `FakeFileGateway`) : Régularisation › « Synchroniser » avec une `PlatformException` → toast d'erreur ; succès → toast avec le nombre ; Réglages › Journal : liste, « Exporter » (un fichier, contenu complet), « Effacer » avec confirmation. Plus l'E2E du ticket.

## Red

- Fichiers de test : `test/domain/log_masking_test.dart`, `test/application/app_log_test.dart`, `test/data/app_log_migration_test.dart`, `test/application/sync_log_test.dart`, `test/ui/screens/sync/sync_toast_test.dart`, `test/ui/screens/settings/log_screen_test.dart`, `integration_test/app_log_test.dart` ; helpers `test/helpers/failing_banking_key.dart`, `test/helpers/log_helpers.dart`
- Lancer : `for f in test/domain/log_masking_test.dart test/application/app_log_test.dart test/data/app_log_migration_test.dart test/application/sync_log_test.dart test/ui/screens/sync/sync_toast_test.dart test/ui/screens/settings/log_screen_test.dart; do timeout 240 flutter test $f 2>&1 | tail -30; done` ; E2E : `just e2e-file app_log`
- API supposée : `lib/domain/log_entry.dart` (`LogLevel{info,warning,error}`, `LogCategory{app,sync,bank,http,ui}`, `LogEntry{timestamp,level,category,message}`), `lib/domain/log_masking.dart` (`maskSensitive`), `lib/application/app_log.dart` (`appLogProvider` → `AppLog` : `info/warning/error(category, message)`, `logAppStart()`, `entries()` plus récentes d'abord, `clear()` ; plafond 2000 ; écritures qui échouent avalées). Textes : toasts « Erreur inattendue », « Accès bancaire expiré », « 4 opérations importées » ; niveaux « Erreur », « Avertissement » ; clés `settings.log`, `log.export`, `log.clear`, `log.clear.confirm` ; fichier `budget-journal-2026-11-27.txt` en `text/plain`. Messages en anglais : début contient « start », fin « imported N », « matched N », « N ms » ; HTTP « GET /accounts/{id}/transactions 200 … ms » ; synchro au lancement : message avec « launch », « skipped » et « recent ».
- En échec : 7 fichiers (36 tests environ), tous faute de symbole manquant (E2E : `PlatformException` non attrapée par « Synchroniser »)
  - log_masking_test (9 tests) — `maskSensitive` n'existe pas
  - app_log_test (6 tests) — `appLogProvider`, `LogEntry`, `LogCategory` n'existent pas
  - app_log_migration_test (1 test) — schéma v10 / `schema_v10` et table du journal absents
  - sync_log_test (8 tests) — `appLogProvider` / `LogCategory` absents ; `runSync`, `BankConnection`, `EnableBankingClient` ne journalisent rien
  - sync_toast_test (3 tests) — `LogEntry` absent ; la `PlatformException` n'est pas attrapée, pas de toast d'erreur ni de succès
  - log_screen_test (4 tests) — `LogCategory` absent ; pas d'écran Journal (`settings.log`, `log.export`, `log.clear`)
  - integration_test/app_log_test (1 test) — `PlatformException` KEYSTORE_FAILURE non attrapée par `_sync`

## Green

- Fichiers : lib/domain/{log_entry,log_masking,log_export,log_repository,budget_error}.dart ; lib/data/db/database.dart (+ .g.dart, schéma v10), lib/data/repositories/drift_log_repository.dart, lib/data/banking/enable_banking_client.dart ; lib/application/{app_log,sync,launch_sync,bank_connection,providers}.dart ; lib/ui/screens/settings/{log_screen,settings_screen}.dart, lib/ui/screens/sync/sync_screen.dart, lib/ui/shell.dart ; lib/main.dart ; lib/l10n/*.arb ; drift_schemas/drift_schema_v10.json, test/data/generated_migrations/{schema,schema_v10}.dart (générés)
- Changement : journal Drift plafonné à 2 000, masqué par `maskSensitive` à toute écriture et sans exception remontée ; client Enable Banking, connexion, synchro et synchro au lancement journalisés (gabarits, codes, noms de types) ; « Synchroniser » attrape tout et affiche un toast typé ; écran Réglages › Journal (liste, export, effacer) ; `main.dart` branche `FlutterError.onError` et `PlatformDispatcher.onError` (type seulement, rapport console gardé en debug) ; bouton Réglages ajouté à l'écran Synchro (requis par l'E2E).
- Suite : 1035 réussis / 3 échoués (baseline 1014 / 0) ; les 3 échecs viennent de défauts des tests rouges (voir ci-dessous). E2E app_log, home, sync_screen : passent. `just lint` : 2 erreurs, toutes dans des fichiers de test rouges.
- Questions ouvertes :
  - `test/application/sync_log_test.dart` n'importe pas `pump_app.dart` : `testNow` est indéfini (le fichier ne compile pas). Avec l'import ajouté sur une copie, 7 tests sur 8 passent.
  - Le même test attend 2 appels `GET /accounts/{id}/balances` ; un seul compte (`acc-uid-1`) est lié, la synchro n'en fait qu'un.
  - `test/data/app_log_migration_test.dart` insère dans `display_order` ; le schéma v9 a `sort_order`.
  - `sync_toast_test` « 4 opérations importées » : la synchro au lancement du shell importe déjà les 4 opérations, le bouton en importe 0 (« 0 opération importée »).

## Answer

- Journal : table Drift (migration v10), entrées `{horodatage, niveau, catégorie, message}`, plafond des 2 000 plus récentes, écritures en échec avalées (`lib/application/app_log.dart`, `lib/data/repositories/drift_log_repository.dart`).
- Confidentialité : messages en gabarits (comptages, statuts HTTP, durées, codes `error` / `PlatformException`, noms de types) ; chemins HTTP avec `{id}` ; `maskSensitive` (`lib/domain/log_masking.dart`) appliqué à chaque écriture (JWT, Bearer, UUID, IBAN, 6 chiffres ou plus, montants, chaînes de requête). Erreurs non attrapées : nom de type seulement ; `FlutterError.presentError` et la console seulement en debug (rien dans logcat en release).
- Journalisé : démarrage, décision de la synchro au lancement, début / fin / échec de chaque synchro, appels Enable Banking, étapes de la connexion d'une banque, erreurs du canal Keystore.
- « Synchroniser » : toute erreur attrapée et journalisée, toast typé (authentification refusée, accès expiré, banque indisponible, erreur inattendue) ; succès : nombre d'opérations importées. Clé l10n `syncFailed` retirée.
- Réglages › Journal : liste (plus récentes d'abord, niveau en couleur et libellé), « Exporter » (un fichier `budget-journal-<date>.txt`), « Effacer » avec confirmation. Ajout hors ticket gardé par la review : un bouton Réglages sur l'écran Synchro.
- Tests corrigés par l'orchestrateur : import `testNow`, un seul appel de soldes pour un compte lié, `sort_order` dans le test de migration, synchro au lancement désactivée dans le test du toast de succès.
- Vérifié : `just test-summary` 1046 verts (baseline 1014), `just lint` propre, E2E `app_log`, `home`, `sync_screen` verts.
