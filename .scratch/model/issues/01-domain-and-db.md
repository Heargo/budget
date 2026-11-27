# Types du domaine, base Drift et données de démo

Status: claimed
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
