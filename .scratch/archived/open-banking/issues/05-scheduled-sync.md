# Synchro au lancement

Status: resolved
Type: task
Blocked by: B04
UI: oui

Spec: `../spec.md`, ADR 0005

## À faire

- Retirer le réglage « Synchro quotidienne » (interrupteur, `dailySyncProvider`, clés l10n) : pas de synchro en arrière-plan (ADR 0004). « Synchro au lancement » passe activé par défaut.
- Au lancement : si « Synchro au lancement » est activée et que la dernière date de plus de 24 h, demander l'authentification puis `runSync`. Si le verrouillage biométrique de l'app est activé, une seule authentification sert aux deux.
- Authentification refusée ou annulée (`AuthDenied`) : pas de synchro, pas d'erreur bloquante ; la Régularisation affiche la date de la dernière synchro et le bouton « Synchroniser ».
- Les échéances programmées échues (A02) sont matérialisées avant le rapprochement.

## Critères d'acceptation

- [ ] Logique de décision testée avec un `Clock` : 23 h depuis la dernière synchro → pas de synchro au lancement ; 25 h → synchro.
- [ ] `AuthDenied` au lancement → aucune synchro, l'accueil s'affiche normalement.
- [ ] Les Réglages n'ont plus d'interrupteur « Synchro quotidienne ».
- [ ] (humain) Sur le téléphone : ouvrir l'app après 24 h demande l'empreinte et importe les transactions.

## Baseline

`just test-summary` : All tests passed! (974 tests, après B04)

## Seams

1. **Décision de synchro au lancement** (fonction pure de `lib/domain/` ou cas d'usage de `lib/application/` dans un `ProviderContainer`, `Clock` fixe, Drift en mémoire) : réglage activé (par défaut) et dernière synchro il y a 25 h → synchro ; 23 h → pas de synchro ; réglage désactivé → pas de synchro ; jamais synchronisé + accès configuré → synchro ; les échéances programmées échues sont matérialisées avant le rapprochement. Attrape la règle des 24 h et l'ordre matérialisation → rapprochement ; rate l'écran.
2. **Lancement de l'app en test widget** (`pumpApp`, `FakeBankingKey` qui refuse ou accepte, client sur `MockClient`) : `AuthDenied` au lancement → aucune synchro, aucune erreur bloquante, l'accueil s'affiche ; la Régularisation montre la date de la dernière synchro et « Synchroniser » ; Réglages : plus d'interrupteur « Synchro quotidienne » (`settings.dailySync` absent), « Synchro au lancement » activée par défaut. Attrape ce que voit l'utilisateur.
3. **E2E** `integration_test/` (fakes) : lancement avec dernière synchro > 24 h → synchro faite, l'accueil s'affiche.

Note : le verrouillage biométrique de l'app n'est qu'un réglage (pas d'écran de verrouillage implémenté) ; « une seule authentification pour les deux » se réduit ici à : aucune authentification de plus que celle de la signature Keystore.

## Red

- Fichiers de test : `test/application/launch_sync_test.dart` (nouveau), `test/ui/screens/sync/launch_sync_test.dart` (nouveau), `integration_test/launch_sync_test.dart` (nouveau), `test/ui/screens/settings/settings_screen_test.dart` (modifié), `test/application/settings_test.dart` (modifié : `dailySync` retiré), `test/application/restore_backup_test.dart` (modifié : la clé `dailySync` devient `syncOnLaunch`).
- Symbole attendu : `launchSyncProvider` dans `lib/application/launch_sync.dart`, `FutureProvider<SyncResult?>` : attend `launchMaterializationProvider`, puis, si `syncOnLaunchProvider` (défaut `true`), accès bancaire configuré et dernière synchro nulle ou ≥ 24 h, lance `runSync` ; renvoie `null` si pas de synchro (aussi sur `AuthDenied` et `BankNotConfigured`, sans lever). Le Shell doit le lancer et signer au moins une fois (la clé est sollicitée).
- Tests existants liés à `dailySync` : `settings_screen_test` (« the switches are labelled… » : interrupteur quotidien retiré), `settings_test` (lecture/écriture `dailySyncProvider` retirée), `restore_backup_test` (clé `'dailySync'`). À supprimer côté lib : `dailySyncProvider`, `dailySyncSettingKey`, `lib/ui/shell.dart` (watch), `lib/application/backup.dart:471` (invalidate), clé l10n `settingsDailySync`, interrupteur `settings.dailySync`.
- Lancer : `timeout 240 flutter test test/application/launch_sync_test.dart test/ui/screens/sync/launch_sync_test.dart test/ui/screens/settings/settings_screen_test.dart` ; `just e2e-file launch_sync`
- En échec : 14 tests
  - launch_sync_test (application, 8 tests) : erreur de compilation, `launch_sync.dart` / `launchSyncProvider` absents (25 h → synchro ; 23 h → pas de synchro ; réglage désactivé ; jamais synchronisé ; accès non configuré ; `AuthDenied` ; matérialisation avant rapprochement ; défaut activé).
  - widget `AuthDenied at launch` — la clé n'est jamais sollicitée au lancement.
  - widget `accepted authentication at launch` — aucune requête bancaire au lancement.
  - widget `after a refused authentication, Régularisation…` — la clé n'est jamais sollicitée (la date et le bouton s'affichent déjà).
  - E2E `Lancement : dernière synchro > 24 h` — aucune requête vers `/accounts/acc-uid-1/transactions`.
  - settings_screen_test `there is no "Synchro quotidienne" switch any more` — le texte et la clé `settings.dailySync` existent encore.
  - settings_screen_test `"Synchro au lancement" is on by default` — le défaut est `false`.

## Green

- Fichiers : `lib/application/launch_sync.dart` (nouveau), `lib/application/settings.dart`, `lib/application/backup.dart`, `lib/ui/shell.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/l10n/app_fr.arb`, `lib/l10n/app_en.arb` (+ l10n régénéré)
- Changement : `launchSyncProvider` attend la matérialisation, puis lance `runSync` si « Synchro au lancement » (défaut `true`), `applicationId` enregistré et dernière synchro nulle ou ≥ 24 h ; toute `Exception` (dont `AuthDenied`) donne `null`. Le Shell le lance dans `initState`. `dailySyncProvider`, sa clé, l'interrupteur, la clé l10n et l'`invalidate` de backup sont retirés.
- Suite : 987 réussis / 0 échoué (baseline 974) ; E2E `launch_sync`, `home`, `sync_screen` verts ; lint propre.
- Questions ouvertes : aucune

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - test/application/restore_backup_test.dart:257 — la clé `dailySync` a été remplacée par `syncOnLaunch`, donc aucun test ne couvre la restauration d'une ancienne sauvegarde contenant `dailySync`. Le code la restaure sans erreur (insertion générique des réglages, backup.dart:402), mais la clé orpheline reste en base — ajouter un test avec une clé `dailySync` héritée.
  - lib/application/launch_sync.dart:23 — `on Exception` absorbe aussi les erreurs réseau et API sans trace ; acceptable pour ne jamais bloquer, mais un log sobre (sans jeton) aiderait à diagnostiquer. Les `Error` (vrais bugs) ne sont pas masquées.
  - lib/application/launch_sync.dart:15 — si la matérialisation lève, la synchro est sautée silencieusement (le provider passe en erreur, non observé) ; voulu, à garder en tête.

## Answer

- `lib/application/launch_sync.dart` : `launchSyncProvider` attend la matérialisation des échéances échues, puis lance `runSync` si « Synchro au lancement » est activée (défaut : oui), l'accès bancaire configuré et la dernière synchro absente ou vieille d'au moins 24 h (`Clock`). Toute `Exception` (`AuthDenied`, accès non configuré, réseau) donne `null` : jamais d'erreur bloquante. Le Shell le lance dans `initState`, sans `await`.
- Une seule authentification : la signature Keystore de `runSync` (le verrouillage biométrique de l'app n'est qu'un réglage, sans écran).
- Retirés : `dailySyncProvider`, sa clé, l'interrupteur « Synchro quotidienne », la clé l10n, l'`invalidate` de la restauration.
- Vérifié : 987 tests verts (baseline 974), `just lint` propre, E2E `launch_sync`, `home`, `sync_screen` verts (green). Considers dans `.scratch/FOLLOWUPS.md`.
- Reste humain : ouvrir l'app sur le téléphone après 24 h (empreinte puis import).
