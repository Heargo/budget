# Types du domaine, base Drift et données de démo

Status: resolved
Type: task
Blocked by: F01
UI: non

Spec: `../spec.md`

## À faire

- `lib/domain/money.dart`, `lib/domain/model/*.dart` (Account, Category, ColorRef, Transaction, TransactionSource), `lib/domain/clock.dart`.
- Interfaces `AccountRepository`, `CategoryRepository`, `TransactionRepository`, `SettingsRepository` (flux `watch…` + écritures).
- `lib/data/db/` : base Drift (tables du spec), migrations à la v1, implémentations des dépôts.
- `lib/data/demo/demo_data.dart` : `DemoData.seed(db)` (spec) ; `lib/main.dart` charge la démo si la base est vide et `--dart-define=DEMO=true`.
- Providers : `databaseProvider`, dépôts, `clockProvider`.
- `pumpApp` (F01) accepte une base en mémoire chargée avec `DemoData` et un `FixedClock(2026-11-27 10:00)` par défaut.

## Critères d'acceptation

- [ ] `Money(184230).format(fr)` = `1 842,30 €` ; `Money(-5420).format(fr)` = `−54,20 €` ; `en` = `€1,842.30`.
- [ ] Sur une base en mémoire avec `DemoData` : solde du Compte courant = 2 148,62 € ; dépenses de novembre de tous les comptes = 2 042,57 € (somme des montants du spec) ; aucun virement compté comme dépense.
- [ ] Un virement enregistré crée deux transactions opposées de même `transferId`.
- [ ] Les flux `watch` émettent après une écriture.

## Baseline

`just test-summary` (develop, d4126e4) : 4 passed, 0 failed.

## Seams

- **`lib/domain/money.dart` (`Money`)**, testé en Dart pur : attrape les centimes, l'arithmétique et le formatage FR/EN (`1 842,30 €`, `−54,20 €`, `€1,842.30`) ; rate la base.
- **Dépôts Drift sur une base en mémoire chargée par `DemoData.seed`** (`AppDatabase(NativeDatabase.memory())` + `DriftAccountRepository`, `DriftTransactionRepository`…, interfaces de `lib/domain/`) : attrape le schéma, les soldes (Compte courant 2 148,62 €), le total des dépenses de novembre (2 042,57 €, virements exclus), la paire de virement de même `transferId`, l'émission des flux `watch` après écriture ; rate l'UI.

## Red

- Fichiers de test : `test/domain/money_test.dart`, `test/data/repositories_test.dart`
- Lancer : `export PATH="$HOME/.local/share/flutter/bin:$PATH"; flutter test test/domain/money_test.dart test/data/repositories_test.dart`
- En échec : 2 fichiers (24 tests), tous en erreur de compilation (symboles `lib/` absents) :
  - `money_test.dart` (10 tests) — `package:budget/domain/money.dart` n'existe pas.
  - `repositories_test.dart` (14 tests : démo, soldes, total novembre, virements, flux `watch`) — `AppDatabase`, `DemoData`, dépôts Drift et modèles n'existent pas.
- Baseline : les 4 tests existants (`app_test.dart`, `architecture_test.dart`) passent toujours.

### API à implémenter tel quel

- `Money(int cents)` const, `.cents`, `+`, `-`, unary `-`, `abs()`, `==`/`hashCode`, `format(String locale, {bool signed = false})` (locale = code `'fr'`/`'en'`, pas de `Locale` Flutter). FR : groupement U+202F, espace avant € U+00A0, moins U+2212 (`1 842,30 €`, `−54,20 €`, `+18,50 €`, `0,00 €`) ; EN : `€1,842.30`.
- Modèles (const constructors, champs nommés) : `lib/domain/model/account.dart` (`Account{id,name,shortName,number,kind,colorRef,openingBalance,bankAccountUid?}`, enum `AccountKind{current,joint,savings}`), `category.dart` (`Category{id,type,name,iconId,colorRef,monthlyBudget?,archived}`, enum `CategoryType{expense,income}`), `color_ref.dart` (`ColorRef.palette(int)`, `ColorRef.custom(int argb)`, const, `==`), `transaction.dart` (`Transaction{id,accountId,date,amount,categoryId?,label,source,transferId?,scheduledPaymentId?,bankReference?}`), `transaction_source.dart` (enum `manual,bank,matched`).
- `AppDatabase(QueryExecutor)` dans `lib/data/db/database.dart`, `close()`.
- Dépôts Drift, constructeur `(AppDatabase db)` :
  - `data/repositories/drift_account_repository.dart` `DriftAccountRepository` : `Stream<List<Account>> watchAll()`, `Stream<Money> watchBalance(String accountId)` (ouverture + somme), `Future<void> add(Account)`.
  - `drift_category_repository.dart` `DriftCategoryRepository` : `Stream<List<Category>> watchAll()` (archivées incluses), `Future<void> upsert(Category)`.
  - `drift_transaction_repository.dart` `DriftTransactionRepository` : `Stream<List<Transaction>> watchAll({DateTime? from, DateTime? to, String? accountId})` (from inclus, to exclu, date décroissante), `Stream<Money> watchExpenseTotal({required DateTime from, required DateTime to, String? accountId})` (somme positive des montants négatifs hors `transferId`), `Future<void> add(Transaction)`, `Future<void> addTransfer({transferId, fromTransactionId, toTransactionId, fromAccountId, toAccountId, amount (positif), date, label})` créant deux transactions opposées de même `transferId`.
  - `drift_settings_repository.dart` `DriftSettingsRepository` : `Stream<String?> watch(String key)`, `Future<void> set(String key, String value)`.
  - Les interfaces correspondantes (`AccountRepository`…) dans `lib/domain/` portent ces mêmes méthodes.
- `DemoData.seed(AppDatabase)` (`Future<void>`), constantes `currentAccountId`, `jointAccountId`, `savingsAccountId`. Libellés attendus : comptes `Compte courant` (number `4821`, kind current), 8 catégories de dépense (dont `Courses`, budget `Money(65000)`) + 3 de revenu, transactions `Boulangerie` (−420, 2026-11-27, manual) et `Carrefour City` (−2340, 2026-11-26, matched). Soldes attendus : courant 214862, joint 96410, livret 842000 ; dépenses novembre 204257 (courant seul : 173227).

## Green

- Fichiers : `lib/domain/{money,clock,account_repository,category_repository,transaction_repository,settings_repository}.dart`, `lib/domain/model/*.dart`, `lib/data/db/database.dart` (+ `database.g.dart` généré), `lib/data/repositories/drift_*_repository.dart`, `lib/data/demo/demo_data.dart`, `lib/application/providers.dart`, `lib/main.dart`
- Changement : domaine (Money en centimes, modèles, Clock, interfaces de dépôt), base Drift v1 (4 tables, lignes nommées `*Row` pour éviter les collisions avec les modèles), dépôts Drift, `DemoData.seed` (+ `isEmpty`), providers (`databaseProvider` à surcharger, `clockProvider`, dépôts), `main` ouvre la base `driftDatabase(name: 'budget')` et charge la démo si `DEMO=true` et base vide.
- Suite : `just test-summary` 28 réussis, 0 échoué (baseline 4/0) ; les 24 tests rouges passent. `just lint` échoue uniquement à cause des fichiers de test rouges (format + `prefer_const_constructors` sur `money_test.dart`/`repositories_test.dart`, intouchables) ; `lib/` est propre (format et analyze). Aucun fichier de test modifié.
- Questions ouvertes : (1) `test/helpers/pump_app.dart` à étendre par l'étape test : base en mémoire + `DemoData.seed` via `databaseProvider.overrideWithValue`, et `clockProvider.overrideWithValue(FixedClock(DateTime(2026, 11, 27, 10)))` par défaut. (2) Corriger format/const des deux tests rouges pour que `just lint` passe.

## Review

- Verdict : ship
- Must fix : aucun (28 tests verts, `just lint` propre, aucun secret ni `DateTime.now()` hors `SystemClock`, `lib/domain/` sans Flutter/Drift)
- Consider :
  - test/data/repositories_test.dart — bornes `from` inclus / `to` exclu de `watchAll` et `watchExpenseTotal` et filtre `accountId` de `watchAll` non testés (une borne inversée passerait au vert) — ajouter un test aux limites du mois
  - lib/data/repositories/drift_account_repository.dart:62 et drift_category_repository.dart:41 — conversion `ColorRef` dupliquée, `?? 0` masque une ligne incohérente — extraire un helper partagé dans `lib/data/`
  - test/helpers/pump_app.dart:~33 — `db!` après `runAsync` nullable — restructurer pour éviter le `!`
  - lib/domain/model/*.dart — `Account`/`Category`/`Transaction` sans `==` (utile aux comparaisons de tests) ; à ajouter quand un ticket en a besoin

## Answer

- Domaine pur : `Money` (centimes, formatage FR/EN fait main : U+202F pour les milliers, U+00A0 avant €, U+2212 pour le moins), modèles, `Clock`, interfaces de dépôt.
- Drift v1 (accounts, categories, transactions, settings), classes de lignes en `*Row`, dépôts Drift, `DemoData.seed` (soldes de la maquette retrouvés via les soldes d'ouverture), providers dans `lib/application/providers.dart`, démo chargée par `main` si `DEMO=true`.
- `pumpApp` monte l'app sur une base démo en mémoire et une horloge fixe au 27/11/2026 10:00.
- Vérifié : 28 tests passés (baseline 4), lint propre, review « ship ». Les remarques `Consider` (bornes des requêtes de dates, helper `ColorRef`) restent à traiter quand un ticket touchera ces fichiers.
