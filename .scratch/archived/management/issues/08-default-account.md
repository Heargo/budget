# Compte par défaut

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: `../spec.md` (Compte par défaut)

## À faire

- `SettingsRepository` : `defaultAccountId` et `homeAccountFilter` (`all` | `default`), lecture en flux et écriture. Sauvegarde JSON : les deux réglages (absents : valeurs par défaut).
- Provider du compte par défaut effectif : le réglage s'il désigne un compte actif, sinon le premier compte actif.
- Réglages : section « Comptes et budget » ; ligne `Key('settings.defaultAccount')` qui ouvre la feuille de comptes existante ; ligne `Key('settings.homeFilter')` à deux choix.
- Ajout : compte présélectionné = compte par défaut (dépense, revenu, « Depuis » d'un virement), sauf `accountId` passé par l'appelant ou édition.
- Comptes : carte sélectionnée à l'ouverture = compte par défaut.
- Filtre de l'accueil et des Statistiques au lancement (`accountFilterProvider`) selon « Accueil ouvert sur ».
- Libellés fr / en.

## Critères d'acceptation

- [ ] Compte par défaut = Joint : une nouvelle dépense est sur Joint ; un virement part de Joint ; Comptes s'ouvre sur Joint.
- [ ] « + Ajouter un paiement programmé » depuis Livret A garde Livret A.
- [ ] « Accueil ouvert sur » = compte par défaut : au lancement, l'accueil et les Statistiques sont filtrés sur Joint ; les pastilles changent toujours le filtre.
- [ ] Archiver Joint : Ajout retombe sur le premier compte actif, sans erreur.
- [ ] Les réglages survivent au redémarrage et à une sauvegarde restaurée.
- [ ] E2E : choisir Joint comme compte par défaut puis saisir une dépense.

## Baseline

`just test-summary` : 738 tests, All tests passed!

## Seams

- **Réglages et providers** : `SettingsRepository` Drift en mémoire (`defaultAccountId`, `homeAccountFilter`), codec de sauvegarde, et le provider du compte par défaut effectif / `accountFilterProvider` au lancement dans un `ProviderContainer` : attrape le repli sur le premier compte actif (compte archivé ou absent), la persistance, la sauvegarde restaurée, le filtre initial ; rate le rendu.
- **Écrans Réglages, Ajout, Comptes, Accueil en test widget** (`pumpApp`, `DemoData`) par `settings.defaultAccount`, `settings.homeFilter` et les textes : attrape la présélection du compte (dépense, revenu, « Depuis »), le compte imposé par l'appelant, la carte sélectionnée à l'ouverture de Comptes, le filtre de l'accueil et des Statistiques ; rate l'app complète.
- **E2E `integration_test/`** : choisir Joint comme compte par défaut puis saisir une dépense.

## Red

- Fichiers de test : `test/application/default_account_test.dart`, `test/ui/screens/settings/default_account_test.dart`, `test/ui/screens/add/default_account_test.dart`, `test/ui/screens/accounts/default_account_test.dart`, `test/ui/screens/dashboard/default_account_test.dart`, `integration_test/default_account_test.dart`, helper `test/helpers/default_account_fixtures.dart`. `test/fixtures/backup/v1.json` inchangé (réglages absents = `"settings": {}`, valeurs par défaut).
- Symboles attendus : `HomeAccountFilter { all, defaultAccount }` dans `lib/domain/settings_repository.dart` ; sur `SettingsRepository` : `watchDefaultAccountId()` (`Stream<String?>`), `setDefaultAccountId(String?)`, `watchHomeAccountFilter()` (`Stream<HomeAccountFilter>`), `setHomeAccountFilter(HomeAccountFilter)` ; clés stockées `defaultAccountId` (id) et `homeAccountFilter` (`all` | `default`) ; `defaultAccountIdProvider` (valeur synchrone `String?`, effectif) dans `lib/application/default_account.dart` ; `accountFilterProvider` initialisé depuis les réglages (reconstruit après `invalidate`).
- Lancer : `flutter test test/application/default_account_test.dart test/ui/screens/settings/default_account_test.dart test/ui/screens/add/default_account_test.dart test/ui/screens/accounts/default_account_test.dart test/ui/screens/dashboard/default_account_test.dart` puis `just e2e-file default_account`
- En échec : 5 fichiers widget/application (toutes les erreurs de compilation : `HomeAccountFilter`, `setDefaultAccountId`, `watch*`, `defaultAccountIdProvider` absents) et l'E2E (assertion : la ligne `settings.defaultAccount` n'existe pas). Comportements couverts : défauts d'installation, persistance et relecture, repli sur le premier compte (id inconnu), filtre au lancement (all / default, choix ultérieur conservé), export et restauration de sauvegarde, lignes et libellés fr/en des Réglages, présélection Ajout (dépense, revenu, « Depuis »), `accountId` imposé (Livret A), carte sélectionnée de Comptes, filtre accueil + Statistiques, pastilles, E2E Joint puis dépense.
- Limite : le modèle `Account` n'a pas de notion d'archive ; « archivé » est testé par un id de compte absent (`acc-ghost`).

## Green

Agent interrompu (suite bloquée par un test) ; terminé par l'orchestrateur. Fichiers : `lib/domain/settings_repository.dart` (`HomeAccountFilter`), `lib/data/repositories/drift_settings_repository.dart`, `lib/application/default_account.dart` (nouveau), `lib/application/dashboard/account_filter.dart`, `lib/application/accounts.dart`, `lib/ui/screens/add/add_screen.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/ui/widgets/account_picker_sheet.dart` (ex `add/account_sheet.dart`, partagée avec les Réglages), ARB fr / en.

Tests corrigés par l'orchestrateur : le dernier test de `test/ui/screens/settings/default_account_test.dart` écrivait deux réglages dans un `runAsync` pendant que l'app les écoutait (blocage en temps simulé) ; les réglages sont maintenant écrits avant `pumpApp(database:)`. L'E2E fait `ensureVisible` sur `settings.back`, sorti de l'écran après le défilement.

## Answer

- Réglages `defaultAccountId` et `homeAccountFilter` (`all` | `default`) dans la table `settings` générique : persistés et sauvegardés sans changement du codec ; absents → valeurs par défaut.
- `defaultAccountIdProvider` : le réglage s'il désigne un compte existant, sinon le premier compte (l'app n'a pas encore d'archivage de compte : le repli est testé avec un id inconnu).
- Réglages : section « Comptes et budget », lignes `settings.defaultAccount` (feuille de comptes partagée) et `settings.homeFilter`.
- Ajout : compte présélectionné = compte par défaut (dépense, revenu, « Depuis »), sauf `accountId` imposé ou édition. Comptes s'ouvre sur le compte par défaut. `accountFilterProvider` démarre selon « Accueil ouvert sur » ; un choix ultérieur est gardé.
- Vérifié : 770 tests verts (baseline 738), `just lint` propre, `just e2e-file default_account`.
