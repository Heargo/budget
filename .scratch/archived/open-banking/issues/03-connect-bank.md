# Connexion d'une banque

Status: resolved
Type: task
Blocked by: B02
UI: oui

Spec: `../spec.md`

## À faire

- Décider et documenter la `redirect_url` (spec) ; configurer le lien profond Android (`app_links`).
- Réglages › Accès bancaire › « Ajouter une banque » : liste des banques (recherche), puis `startAuth` → navigateur externe (`url_launcher`) → retour → `createSession` → écran d'association des comptes bancaires aux comptes de l'app (ou création d'un compte), `valid_until` affiché, « Renouveler l'accès ».
- Le navigateur et le lien de retour passent par une interface (`AuthBrowser`) : fake dans les tests.

## Critères d'acceptation

- [ ] Parcours complet sur fakes (client HTTP mocké + `AuthBrowser` fake qui renvoie un `code`) : 2 comptes bancaires associés à Compte courant et Compte joint.
- [ ] `state` différent au retour → erreur, aucune session créée.
- [ ] La carte Accès bancaire affiche « Accès actif · renouveler avant le <date> » ; 7 jours avant l'échéance, une alerte s'affiche sur l'accueil.
- [ ] E2E (fakes) : ajouter une banque et associer un compte.
- [ ] (humain) Parcours réel avec la vraie banque sur le téléphone : noté dans `## Comments`.

## Baseline

`just test-summary` : All tests passed! (924 tests, après B02)

## Seams

1. **Cas d'usage de connexion** (`lib/application/`, `ProviderContainer`, Drift en mémoire, `EnableBankingClient` sur `MockClient` + fixtures, `FakeBankingKey`, fake `SecretStore`, fake `AuthBrowser` qui renvoie `code` et `state`, `Clock` fixe) : liste des banques → `startAuth` → retour → `createSession` → association de 2 comptes bancaires à Compte courant et Compte joint, session et `uid` dans le `SecretStore`, `valid_until` conservé ; `state` différent → erreur, aucune session créée (aucun `POST /sessions`). Attrape le protocole et l'état persistant ; rate le vrai navigateur et le lien profond.
2. **Écrans en test widget** (`pumpApp`, mêmes fakes) : Réglages › Accès bancaire › « Ajouter une banque » (recherche dans la liste, association des comptes ou création d'un compte), carte « Accès actif · renouveler avant le <date> », « Renouveler l'accès » ; accueil : alerte 7 jours avant l'échéance, pas avant. Attrape ce que voit l'utilisateur.
3. **E2E** `integration_test/` (fakes) : ajouter une banque et associer un compte.

## Red

- Fichiers de test : `test/application/bank_connection_test.dart`, `test/ui/screens/settings/connect_bank_test.dart`, `integration_test/connect_bank_test.dart`, helper `test/helpers/bank_connection_setup.dart` (`FakeBankServer`, `FakeAuthBrowser`, `bankConnectionOverrides`).
- Lancer : `timeout 120 flutter test test/application/bank_connection_test.dart test/ui/screens/settings/connect_bank_test.dart` ; `just e2e-file connect_bank`
- Symboles à créer (choisis par les tests) :
  - `lib/domain/auth_browser.dart` : `abstract interface class AuthBrowser { Future<Uri> authorize(Uri url); }` (renvoie l'URI de retour `redirect_url?code=…&state=…` ; `AuthDenied` si annulé). `authBrowserProvider` et `bankHttpClientProvider` (`http.Client`) dans `providers.dart`.
  - `SecretKeys.sessionId`, `SecretKeys.sessionValidUntil` (ISO UTC) ; les `uid` et l'association uid → id de compte sont aussi dans le `SecretStore`.
  - `lib/application/bank_connection.dart` : `bankConnectionProvider` → objet avec `listBanks()` (`List<Aspsp>`), `connect(Aspsp)` (`BankSession`; `valid_until` demandé = maintenant + 180 j ; `valid_until` conservé = celui de la réponse de session, soit `access.valid_until` : l'appelant `EnableBankingClient.createSession` doit donc l'exposer), `linkAccounts(Map<uid, accountId>)`, `linkedAccounts()`, `validUntil()` (`DateTime?` UTC). `BankStateMismatch` (`BudgetError`) si le `state` diffère.
  - Clés UI : `settings.bank.add`, `settings.bank.renew`, `bank.search`, `bank.link.<uid>` (menu), `bank.link.<uid>.<accountId>`, `bank.link.<uid>.new`, `bank.newAccount.name`, `bank.newAccount.save`, `bank.link.save`, `bank.connect.error`, `home.bankExpiry` (alerte accueil : visible à ≤ 7 jours de `valid_until`). Textes : « Ajouter une banque » (liste des banques par leur nom), « Accès actif · renouveler avant le <date> » (année 2027 présente), « Renouveler l'accès ».
- En échec : 9 tests (2 + 6 + 1 E2E), tous au rouge par symboles manquants (compilation) :
  - bank_connection_test : liste/consent/session/association de 2 comptes — `bankConnectionProvider`, `AuthBrowser`, `SecretKeys.sessionId` absents
  - bank_connection_test : `state` différent → aucune session — `BankStateMismatch` absent
  - connect_bank_test : ajout d'une banque (recherche, consentement, 2 comptes associés) — `settings.bank.add`, providers absents
  - connect_bank_test : création d'un compte depuis l'association — idem
  - connect_bank_test : `state` différent → erreur `bank.connect.error`, aucune session
  - connect_bank_test : « Renouveler l'accès » reprend la même banque
  - connect_bank_test : la carte affiche « Accès actif · renouveler avant le … 2027 »
  - connect_bank_test : alerte accueil à 7 jours / pas d'alerte à 8 jours
  - integration_test/connect_bank_test : ajouter une banque et associer un compte — build impossible tant que les symboles manquent

## Green

- Fichiers : `lib/domain/auth_browser.dart` (+ `bankRedirectUrl`), `lib/domain/bank_access_expiry.dart`, `lib/domain/secret_store.dart`, `lib/domain/budget_error.dart`, `lib/application/bank_connection.dart`, `lib/application/providers.dart`, `lib/data/banking/system_auth_browser.dart`, `lib/data/banking/enable_banking_client.dart` (`BankSession.validUntil`), `lib/ui/screens/settings/add_bank_screen.dart`, `settings_screen.dart`, `home_screen.dart`, ARB fr/en, `android/app/src/main/AndroidManifest.xml`, `pubspec.yaml`/`pubspec.lock` (`url_launcher`, `app_links`), `.scratch/open-banking/spec.md`.
- Changement : cas d'usage `BankConnection` (liste, `connect` avec contrôle du `state`, `renew`, liens uid → compte et `valid_until` dans le `SecretStore`) ; écran « Ajouter une banque » (recherche, association par menu ou nouveau compte) ; carte « Accès actif · renouveler avant le … » et « Renouveler l'accès » ; alerte `home.bankExpiry` à ≤ 7 jours ; `SystemAuthBrowser` (url_launcher + app_links), filtre d'intention `dev.budget.app://bank-callback`, décision et réserve dans le spec.
- Suite : 927 réussis, 1 échoué (baseline : 924 ; +2 application, +6 widget -1, +1 E2E hors `flutter test`). E2E `connect_bank` : passe. `just lint` propre. Aucun fichier de test modifié.
- Questions ouvertes : le test « a bank account can go to a new app account » (`test/ui/screens/settings/connect_bank_test.dart` l.108-111) lit `watchAll().first` hors `tester.runAsync` : le corps du test passe mais le teardown (fermeture Drift) ne se termine jamais, quelle que soit l'implémentation (reproduit sur la base seule). Il faut l'envelopper dans `tester.runAsync`, comme `entry_date_test.dart`. Au renouvellement, l'écran d'association n'est pas rouvert (les `uid` sont supposés stables) : à vérifier à l'essai réel, comme la `redirect_url`.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/ui/screens/settings/settings_screen.dart (carte) — « Accès actif » s'affiche aussi après `valid_until` dépassé (l'alerte d'accueil le couvre, pas la carte) — afficher « Accès expiré » via `bankAccessExpiresSoon`/horloge.
  - lib/application/bank_connection.dart:103 — `renew` ne rouvre pas l'association si les `uid` changent — à vérifier à l'essai réel (déjà noté).
  - lib/application/bank_connection.dart:71 — `Uuid().v4()` pour le `state` : justifié (aléa de sécurité), mais pas injectable ; acceptable car le test réutilise le `state` envoyé.
  - lib/ui/screens/settings/add_bank_screen.dart — `_LinkForm` mute `links` passé par le parent puis `onChanged` : état partagé discret, préférer un callback `onLink(uid, id)`.
  - Réserve `redirect_url` (schéma custom) : à valider avec la vraie banque (ticket humain).

## Answer

- `redirect_url` : schéma custom `dev.budget.app://bank-callback` (constante `bankRedirectUrl`, `lib/domain/auth_browser.dart`), filtre d'intention Android sur l'activité `singleTop`. Décision et repli https documentés dans `spec.md` ; **à vérifier au premier essai réel** (la doc Enable Banking n'est pas accessible depuis le conteneur de dev).
- `AuthBrowser` (domaine) ; `SystemAuthBrowser` (`url_launcher` externe + `app_links`, écoute du lien avant ouverture, timeout).
- `lib/application/bank_connection.dart` : `listBanks`, `connect` (contrôle du `state` avant toute écriture et avant `createSession` → `BankStateMismatch`), `renew`, `linkAccounts`, `linkedAccounts`, `validUntil`. Session, `valid_until`, banque et association `uid` → compte dans le `SecretStore` ; rien de nouveau en base.
- UI : écran « Ajouter une banque » (recherche, association par compte ou création d'un compte), carte « Accès actif · renouveler avant le … », « Renouveler l'accès », alerte `home.bankExpiry` sur l'accueil à 7 jours ou moins.
- Test corrigé par l'orchestrateur : lecture Drift dans `tester.runAsync` (`connect_bank_test.dart`), sans quoi le teardown bloquait la suite.
- Reportés à B04 (notés dans son ticket) : état expiré de la carte selon l'horloge ; `uid` supposés stables au renouvellement.
- Vérifié : `just test-summary` 933 verts (baseline 924), `just lint` propre, `just e2e-file connect_bank` vert (green).
