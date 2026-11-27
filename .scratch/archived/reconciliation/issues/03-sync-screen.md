# Écran Régularisation

Status: resolved
Type: task
Blocked by: Z02, F02
UI: oui

Spec: `../spec.md`

## À faire

- Écran de la maquette : pastille « N à vérifier » / « Tout est à jour », carte noire (source, dernière synchro, compteurs Rapprochées auto / À vérifier / Règles, bouton « Synchroniser maintenant » avec état en cours), cartes d'items (pastille du type, date · compte, lignes BANQUE / SAISIE, explication, 2 actions ; une fois résolu : coche + texte, carte atténuée en bas), « Règles apprises ».
- Pastille de compteur sur l'onglet Synchro de la barre.

## Critères d'acceptation

- [x] Avec la démo : 5 items, pastille de barre « 5 ».
- [x] « Corriger à 54,00 € » résout l'item (texte « Montant corrigé à 54,00 € et lié »), la barre passe à 4, l'opération de l'accueil vaut −54,00 €.
- [x] « Lier + créer une règle » ajoute la règle à la liste.
- [x] « Synchroniser maintenant » lance `runSync` (fake) et met à jour « Dernière synchro ».
- [x] E2E : résoudre les 5 items → « Tout est à jour ».

## Baseline

`just test-summary` (develop, après Z02) : 337 passed, 0 failed. `just e2e-summary` : 16 passed (100 s).

## Seams

- **Écran Régularisation** en test widget (`pumpApp` avec un `FakeBankSource` alimenté par `test/fixtures/bank/five_cases.json` en override de `bankSourceProvider`, démo, `Clock` fixe) : attrape les 5 items et la pastille « 5 » de la barre, « Corriger à 54,00 € » (texte « Montant corrigé à 54,00 € et lié », barre à 4, opération de l'accueil à −54,00 €), « Lier + créer une règle » qui ajoute la règle à la liste, « Synchroniser maintenant » qui lance `runSync` et met à jour « Dernière synchro », « Tout est à jour » quand plus rien n'est ouvert ; rate l'app complète.
- **E2E `integration_test/sync_screen_test.dart`** : résoudre les 5 items → « Tout est à jour » (même override de `bankSourceProvider`).

La logique (synchro, décisions) est déjà couverte par `test/application/sync_test.dart` (Z02) ; ce ticket n'en ajoute que l'écran.

## Red

- Fichiers de test : `test/ui/screens/sync/sync_screen_test.dart`, `integration_test/sync_screen_test.dart`, helper `test/helpers/sync_setup.dart` (démo + 3 saisies + une synchro préalable contre `five_cases`)
- Lancer : `flutter test test/ui/screens/sync/sync_screen_test.dart` ; `just e2e-file sync_screen`
- Conventions que le green doit suivre : textes FR de la maquette (types « Nouvelle transaction », « Écart de montant », « Libellé à lier », « Virement interne », « Saisie non trouvée » ; actions « Ajouter », « Corriger à 54,00 € », « Lier + créer une règle », « Lier », « Lier en virement », « Payé en espèces » ; « Lié · règle créée pour les prochaines synchros ») ; pastille « N à vérifier » / « Tout est à jour » ; libellés « Rapprochées auto », « À vérifier », « Règles », « Règles apprises », « BANQUE », « SAISIE » ; « Dernière synchro aujourd'hui HH:mm » (heure du `Clock`) ; la règle affiche le nom de la catégorie (« Abonnements ») ; pastille de la barre sur l'onglet (tooltip « Synchro », le dernier des deux, l'accueil en ayant aussi un) masquée à 0.
- En échec : 7 tests
  - sync_screen_test : 5 items + pastille « 5 » — onglet Synchro encore un PlaceholderScreen (« 5 à vérifier » absent)
  - sync_screen_test : carte noire (compteurs, bouton, dernière synchro) — textes absents
  - sync_screen_test : Corriger à 54,00 € — bouton absent
  - sync_screen_test : Lier + créer une règle — bouton absent
  - sync_screen_test : Synchroniser maintenant — « Dernière synchro aujourd'hui 06:02 » absent
  - sync_screen_test : Tout est à jour — boutons d'action absents
  - integration_test/sync_screen_test : résoudre les 5 items → Tout est à jour — « 5 à vérifier » absent

## Green

- Fichiers : `lib/ui/screens/sync/sync_screen.dart` (nouveau), `lib/ui/shell.dart`, `lib/application/sync.dart`, `lib/l10n/app_fr.arb`, `app_en.arb` (+ `app_localizations*.dart` régénérés)
- Changement : onglet Synchro = `SyncScreen` (pastille, carte noire avec compteurs et bouton avec état « en cours », cartes d'items avec 2 actions, cartes résolues atténuées en bas, règles apprises). `sync.dart` gagne `lastSyncProvider` (mis à jour à la fin de `runSync`), `rulesProvider`, `resolvedItemsProvider`. La barre lit `openItemsProvider` pour la pastille de l'onglet.
- Suite : 340 réussis / 3 échoués (baseline 337 + 3 nouveaux verts sur 6). Lint propre. `git diff --name-only` : aucun fichier de test. `just e2e-file sync_screen` ÉCHOUE (voir ci-dessous).
- Questions ouvertes (tests rouges à corriger, je n'y ai pas touché) :
  - Espace : `Money.format` produit une espace insécable avant « € » (U+00A0, comme partout dans l'app et les autres tests), mais `sync_screen_test.dart` (« Corriger à 54,00 € », « Montant corrigé à 54,00 € et lié », « −54,00 € ») et `integration_test/sync_screen_test.dart` (« Corriger à 54,00 € ») utilisent une espace normale. Cela fait échouer « Corriger à 54,00 € », « Tout est à jour » et l'E2E. Avec U+00A0 dans des copies temporaires, ces tests et l'E2E passent.
  - « Synchroniser maintenant » : `_settle` n'attend qu'une fenêtre réelle de 100 ms puis `pumpAndSettle` (sans temps réel). `runSync` (requêtes Drift) a besoin d'au moins deux fenêtres réelles dans la fausse zone : l'écran reste sur « Synchronisation… » / « 06:02 ». Avec deux `runAsync` + `pump` ça passe. Le test devrait attendre davantage (ou boucler) ; je n'ai pas contourné avec du code de production.

## Review

Verdict : ship. Must fix : aucun. Consider reportés dans `.scratch/FOLLOWUPS.md` (erreur de `runSync` non affichée, `ref.read` après `await` sans `mounted`, compteur « Rapprochées auto » global, `markSynced` en double, ARB reformatés).

## Answer

- UI : l'onglet Synchro devient `SyncScreen` (`lib/ui/screens/sync/sync_screen.dart`) : pastille « N à vérifier » / « Tout est à jour », carte noire (source, dernière synchro, compteurs Rapprochées auto / À vérifier / Règles, « Synchroniser maintenant » avec état en cours), cartes d'items (type, date · compte, lignes BANQUE / SAISIE, 2 actions ; résolues atténuées en bas), « Règles apprises » ; pastille de compteur sur l'onglet de la barre, masquée à 0.
- Application : `lastSyncProvider`, `rulesProvider`, `resolvedItemsProvider` (`lib/application/sync.dart`).
- Orchestrateur, tests rouges corrigés : espace insécable (U+00A0) avant « € » dans les montants attendus ; `_settle` laisse 5 tours réels à Drift avant `pumpAndSettle` (une synchro enchaîne plusieurs requêtes).
- Vérifié : 343 passed (baseline 337), `just lint` propre, `just e2e-summary` 17/17 en 115 s.
