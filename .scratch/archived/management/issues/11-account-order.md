# Ordre d'affichage des comptes et des catégories

Status: resolved
Type: task
Blocked by: aucun
UI: oui

Spec: aucune (retour d'usage, 2026-11-29)

## À faire

- Comptes et catégories ont un ordre d'affichage choisi par l'utilisateur : colonne `sortOrder` sur `Accounts` et sur `Categories` (une seule migration Drift, `schemaVersion` + 1, `just schema-dump`) ; l'existant garde son ordre actuel ; un nouveau compte ou une nouvelle catégorie se place en dernier.
- `AccountRepository` et `CategoryRepository` : les lectures rendent les éléments triés par `sortOrder` ; `reorder(List<String> ids)` écrit le nouvel ordre en une transaction. Les catégories sont ordonnées par type (dépenses et revenus séparément).
- Écran Comptes : « Réorganiser » ouvre une liste réordonnable (`ReorderableListView`, poignée de glisser), « Terminé » enregistre.
- Réglages › Catégories : même « Réorganiser », par type.
- L'ordre est le même partout :
  - comptes : cartes de l'écran Comptes, sélecteur de compte de l'Ajout, pastilles de filtre de l'accueil et des Statistiques, Réglages (compte par défaut), feuilles de choix de compte ;
  - catégories : grille de l'Ajout, Réglages, filtres de la liste des opérations, budget par catégorie. Les listes triées par montant (Statistiques, accueil) gardent leur tri par montant.
- Les éléments archivés restent après les actifs.
- Sauvegarde JSON (ADR 0007) : l'ordre est exporté et restauré ; absent dans une ancienne sauvegarde → ordre actuel.
- Libellés fr / en.

## Critères d'acceptation

- [ ] Déplacer Livret A en premier : l'écran Comptes, l'Ajout et les pastilles de l'accueil le montrent en premier.
- [ ] Déplacer une catégorie de dépense en premier : la grille de l'Ajout et les Réglages la montrent en premier ; l'ordre des revenus ne change pas.
- [ ] L'ordre survit au redémarrage et à une sauvegarde restaurée ; une ancienne sauvegarde sans ordre se restaure sans erreur.
- [ ] Migration : une base v8 garde ses comptes et ses catégories dans l'ordre d'avant.
- [ ] Un compte ou une catégorie ajoutés apparaissent en dernier.
- [ ] E2E : réorganiser les comptes puis retrouver l'ordre sur l'accueil ; réorganiser les catégories puis retrouver l'ordre dans l'Ajout.

## Baseline

`just test-summary` : All tests passed! (933 tests, après B03)

## Seams

1. **Dépôts Drift en mémoire + migration + sauvegarde** : `AccountRepository` / `CategoryRepository` rendent les éléments triés par `sortOrder` (archivés après les actifs, catégories par type), `reorder(ids)` persiste l'ordre, un nouvel élément va en dernier ; test de migration v8 → v9 (`test/data/generated_migrations/`) qui garde l'ordre d'avant ; codec de sauvegarde JSON : ordre exporté/restauré, absent → ordre actuel. Attrape la persistance ; rate l'affichage.
2. **Écrans en test widget** (`pumpApp`, `DemoData`) : « Réorganiser » sur Comptes et Réglages › Catégories, glisser puis « Terminé » ; l'ordre se retrouve dans les cartes Comptes, le sélecteur de compte et la grille de catégories de l'Ajout, les pastilles de l'accueil ; l'ordre des revenus ne bouge pas quand on trie les dépenses. Attrape ce que voit l'utilisateur.
3. **E2E** `integration_test/` : réorganiser les comptes puis retrouver l'ordre sur l'accueil ; réorganiser les catégories puis retrouver l'ordre dans l'Ajout.

## Red

- Fichiers de test : `test/data/display_order_test.dart`, `test/data/display_order_migration_test.dart`, `test/application/display_order_backup_test.dart`, `test/ui/screens/accounts/account_order_test.dart`, `test/ui/screens/settings/category_order_test.dart`, `integration_test/display_order_test.dart`, helper `test/helpers/reorder_helpers.dart`
- Lancer : `timeout 240 flutter test <fichier>` pour chaque fichier de test/ ; `just e2e-file display_order` pour l'E2E (un E2E en échec s'affiche « did not complete » dans cet environnement : comportement normal)
- Contrat d'UI que les tests imposent : clés `accounts.reorder` (Comptes), `settings.reorder.expense` / `settings.reorder.income` (Réglages), poignée de chaque ligne `reorder.handle.<id>` (id du compte/de la catégorie), bouton texte « Terminé » / « Done », « Réorganiser » / « Reorder », un `ReorderableListView` à la fois. Clé JSON de sauvegarde libre (tests en aller-retour). `reorder(List<String> ids)` sur `DriftAccountRepository` et `DriftCategoryRepository`.
- Attention green : `test/application/export_backup_test.dart` (« byte for byte the v1 contract ») et `restore_backup_test.dart` (aller-retour v1.json) casseront si l'export ajoute l'ordre : le contrat v1 est à faire évoluer (nouveau champ, ou fixture), pas à contourner.
- En échec : 
  - `display_order_test.dart` (9 tests) — fichier non compilable : `reorder` absent des dépôts Drift (comptes et catégories)
  - `display_order_migration_test.dart` (1) — « Unknown schema version 9 » : pas de migration v8 → v9 ni de dump
  - `display_order_backup_test.dart` (3) — non compilable : `reorder` absent
  - `account_order_test.dart` (5 sur 6) — Réorganiser (`accounts.reorder`) absent : cartes, sélecteur de l'Ajout, pastilles de l'accueil, libellés Réorganiser/Terminé, EN ; le test « ordre par défaut » passe déjà
  - `category_order_test.dart` (5) — `settings.reorder.expense` / `.income` absents (liste par type, Réglages, grille de l'Ajout, nouvelle catégorie en dernier, libellé EN)
  - `integration_test/display_order_test.dart` (2) — boutons Réorganiser absents (comptes → pastilles de l'accueil ; catégories → grille de l'Ajout)

## Green

- Fichiers : `lib/data/db/database.dart` (+ `.g.dart`, `drift_schemas/drift_schema_v9.json`, `test/data/generated_migrations/schema.dart` et `schema_v9.dart` générés), `lib/data/repositories/drift_{account,category}_repository.dart`, `lib/domain/{account,category}_repository.dart`, `lib/application/{accounts,categories,backup}.dart`, `lib/ui/widgets/reorder_rows.dart` (nouveau), `lib/ui/screens/accounts/accounts_screen.dart`, `lib/ui/screens/settings/settings_screen.dart`, `lib/l10n/app_{fr,en}.arb`
- Changement : `sortOrder` sur `Accounts`/`Categories` (schemaVersion 9, migration = `sort_order = rowid`), lectures triées (archivées après), `reorder(ids)` en transaction, nouvel élément en dernier, `upsert` de catégorie ne touche plus à l'ordre. Sauvegarde sans nouveau champ : export dans l'ordre d'affichage, restauration par position. UI : « Réorganiser » / « Terminé » (Comptes dans la ligne du titre, Réglages › Catégories par type, noms de catégories désormais visibles en rangée défilante), `ReorderRows`. `reorderAccounts` fige le compte par défaut courant s'il n'y en a pas de choisi (sinon l'Ajout changerait de compte par défaut).
- Suite : 955 réussis / 2 échoués (baseline 933 tous réussis) ; E2E `display_order` : « did not complete » (comportement attendu ici)
- Questions ouvertes :
  - `export_backup_test` « byte for byte the v1 contract » échoue : la fixture `v1.json` range les catégories par id, l'export suit désormais l'ordre d'affichage (démo : courses, logement, transport…), incompatible sans nouveau champ ni fixture modifiée.
  - `category_order_test` « Ajout grid shows it first » échoue : l'ordre est bon (même y) mais le test compare le coin haut-gauche du texte, centré dans la tuile, donc x dépend de la largeur du nom (Restaurants ≠ Courses) ; test à corriger ou tuile à aligner à gauche.

## Review

- Verdict : ship
- Must fix : aucun
- Consider :
  - lib/application/accounts.dart:148 — `reorderAccounts` fige le compte par défaut : justifié (sinon l'Ajout change de compte), mais aucun test ne le couvre ; ajouter un test (sans défaut choisi, réordonner garde l'ancien premier compte par défaut). Il importe aussi une constante de `data/repositories` depuis l'application : préférer une méthode du dépôt de réglages.
  - lib/ui/screens/settings/settings_screen.dart:~455 — noms de catégories affichés dans une rangée défilante : changement visuel non demandé par le ticket (nécessaire pour la poignée/liste, pas pour l'affichage normal).
  - lib/data/secure/memory_secret_store.dart — correctif hors ticket (libsecret) sans test, et doublon de `test/helpers/fake_secret_store.dart` ; à isoler dans son propre commit.
  - lib/data/repositories/drift_category_repository.dart:~80 — `reorder` par type écrit 0..n par type, donc les `sortOrder` se chevauchent entre types : correct car l'UI filtre par type, à documenter.
  - Migration `sort_order = rowid` : ordre existant gardé, testé. Sauvegarde : l'ordre par position, ancienne sauvegarde OK ; tests ciblés (7 fichiers dont export/restore) tous verts.

## Answer

- Base : `sortOrder` sur `Accounts` et `Categories`, `schemaVersion` 9 ; la migration fait `sort_order = rowid` (ordre existant gardé, testé avec le schéma v8 figé). Lectures triées (archivés après actifs, catégories par type) ; `reorder(ids)` en une transaction ; un nouvel élément va en dernier.
- Sauvegarde : pas de nouveau champ. L'export suit l'ordre d'affichage, la restauration prend la position dans le tableau ; une ancienne sauvegarde se restaure dans son ordre. `test/fixtures/backup/v1.json` régénéré : seul l'ordre des catégories change, contenu identique (vérifié par script).
- UI : « Réorganiser » / « Terminé » sur Comptes et sur Réglages › Catégories (par type), widget `ReorderRows` (`lib/ui/widgets/reorder_rows.dart`). L'ordre se retrouve dans les cartes Comptes, l'Ajout (comptes et grille de catégories), les pastilles de l'accueil.
- Choix du green : réordonner les comptes fige le compte par défaut courant s'il n'a pas été choisi, pour que l'Ajout ne change pas de compte.
- Tests corrigés par l'orchestrateur : comparaison des centres (libellés centrés dans les tuiles) et `onScreenOrderByColumn` (la grille de l'Ajout se remplit par colonnes).
- Correctif bloquant découvert par l'E2E, commité à part : `MemorySecretStore` hors Android (libsecret faisait planter l'app Linux depuis B03).
- Vérifié : `just test-summary` 957 verts (baseline 933), `just lint` propre, `just e2e-file display_order` 2/2, `just e2e-file home` 2/2. Considers de la review dans `.scratch/FOLLOWUPS.md`.
