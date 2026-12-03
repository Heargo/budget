# Pointage d'un compte avec l'historique de la banque (domaine)

Status: resolved
Type: task
Blocked by: aucun
UI: non

Spec : `../spec.md` (Pointage, Décomposition de l'écart).

## À faire

- `lib/domain/reconciliation/gap_review.dart` : `pointAccount({required String accountId, required List<Transaction> entries, required List<BankTransaction> bank, required DateTime from, required DateTime today, int toleranceDays = 7, Set<(String entryId, String bankReference)> rejected = const {}, List<LearnedRule> rules = const []})` → `GapReview`.
- `GapReview` : `confirmed` (validées par la banque), `pointed` (auto), `toConfirm`, `missingInApp` (`List<BankTransaction>`, chacune avec la saisie de même montant hors tolérance la plus proche, si elle existe), `pendingAtBank`, `absentFromBank` (`List<Transaction>`), et `GapBreakdown breakdown({required Money appBalance, required Money bankBalance})` : `gap`, `missing`, `absent`, `pending`, `beforePeriod`, `isExplained`.
- Saisies prises en compte : celles du compte, datées de `from` à `today` inclus ; les autres sont ignorées. Transactions bancaires : celles du compte dans la même période.
- Réutiliser `normalizeLabel` et la logique de libellé proche de `reconcile` (extraire `_sameLabel` en fonction partagée si besoin, sans changer `reconcile`).

## Critères d'acceptation

- [x] Saisie `matched` avec `bankReference` présente dans l'historique ⇒ `confirmed`, quel que soit le décalage.
- [x] Carrefour −62,15 le 17/11 et `CB CARREFOUR CITY` −62,15 le 19/11, tolérance 7 ⇒ `pointed` (décalage +2 j).
- [x] Amazon −34,99 le 11/11, `CB AMAZON PAYMENTS` −34,99 le 15/11 : tolérance 3 ⇒ une manquante (avec Amazon signalée à 4 j) et une absente ; tolérance 7 ⇒ pointée.
- [x] Resto midi −14,50 le 20/11, `CB SUMUP *CHEZ PAUL` −14,50 le 21/11 ⇒ `toConfirm` ; la même paire dans `rejected` ⇒ une manquante et une absente.
- [x] Deux saisies de même montant et même libellé à 1 et 3 jours d'une transaction ⇒ la plus proche est pointée, l'autre reste libre.
- [x] Saisies sans paire datées du 25/11 et du 26/11 (today 27/11) ⇒ `pendingAtBank` ; du 12/11 ⇒ `absentFromBank`.
- [x] Jeu de la maquette (Compte courant, novembre, tolérance 7, app 2 148,62 €, banque 2 064,02 €) ⇒ écart +84,60 € = manquantes +88,40 + absentes −9,50 + en attente −39,30 + avant la période +45,00 ; depuis le 1er octobre ⇒ avant la période 0, manquantes +133,40.
- [x] Ne reste que des saisies en attente ⇒ `isExplained` ; une paire à confirmer restante ⇒ non expliqué.

## Baseline

`just test-summary` : `+1351: All tests passed!` (develop, avant Q01).

## Seams

1. **`pointAccount(...)` → `GapReview` de `lib/domain/reconciliation/gap_review.dart`** (Dart pur, `today` en paramètre, `Transaction` / `BankTransaction` / `LearnedRule` construits dans le test, chiffres de la maquette) : attrape la classification (confirmées, pointées, à confirmer, manquantes avec saisie hors tolérance la plus proche, en attente, absentes), la tolérance, les paires refusées, le choix de la saisie la plus proche, le filtre compte/période et la décomposition `breakdown` (somme exacte en centimes, `beforePeriod`, `isExplained`). Rate : le chargement de l'historique bancaire et l'écriture des liens (Q02), l'écran (Q03).
2. **`reconcile(...)` existant** (tests actuels de `test/domain/reconciliation/`, inchangés) : attrape une régression si la logique de libellé proche est extraite en fonction partagée. Rate : rien de neuf, garde-fou seulement.

## Red

- Fichiers de test : `test/domain/reconciliation/gap_review_test.dart`
- Lancer : `flutter test test/domain/reconciliation/gap_review_test.dart`
- Noms de types imposés par les tests (non fixés par le ticket) : `GapPair { Transaction entry; BankTransaction bank; int offsetDays }` (offsetDays = date banque − date saisie) pour `confirmed`, `pointed`, `toConfirm` ; `GapMissing { BankTransaction bank; Transaction? nearestEntry; int? nearestEntryDays }` (jours en valeur absolue) pour `missingInApp` ; `GapBreakdown` : `gap`, `missing` (+ somme des montants bancaires opposés), `absent`, `pending` (somme des montants des saisies), `beforePeriod`, `isExplained`.
- Décision du seuil « en attente » : saisie sans paire datée d'au plus `bankDateDaysAfter` (5) jours avant `today`, inclus, indépendamment de `toleranceDays` (6 j ⇒ absente, 5 j ⇒ en attente). Ordre : les transactions bancaires sont parcourues de la plus ancienne à la plus récente.
- En échec : 15 tests, tous pour la même raison (`lib/domain/reconciliation/gap_review.dart`, `pointAccount` et `GapReview` n'existent pas, erreur de compilation) :
  - confirmed par bankReference quel que soit le décalage
  - pointée Carrefour +2 j
  - tolérance 3 / 7 sur Amazon (manquante à 4 j, absente ; puis pointée)
  - manquante sans saisie proche (nearestEntry null)
  - à confirmer Resto midi, puis paire refusée
  - la plus proche de deux saisies identiques est pointée
  - en attente (25/11, 26/11) vs absente (12/11)
  - filtre compte / période
  - maquette novembre : +84,60 = 88,40 − 9,50 − 39,30 + 45,00
  - maquette depuis le 1er octobre : avant la période 0, manquantes +133,40
  - seules des saisies en attente ⇒ isExplained
  - paire à confirmer restante ⇒ non expliqué

## Green

- Fichiers : `lib/domain/reconciliation/gap_review.dart` (nouveau), `lib/domain/reconciliation/reconciliation.dart` (`_sameLabel` et `_daysBetween` rendus publics en `sameLabel` / `daysBetween`, logique inchangée)
- Changement : `pointAccount` filtre compte/période, confirme par `bankReference`, puis parcourt les transactions bancaires de la plus ancienne à la plus récente, chacune prenant sa meilleure saisie libre de même montant dans la tolérance (libellé proche d'abord, puis la plus proche en date ; libellé proche ⇒ pointée, sinon à confirmer ; paires refusées exclues). Le reste est `missingInApp` (avec saisie la plus proche), `pendingAtBank` (au plus `bankDateDaysAfter` = 5 jours avant `today`, indépendamment de la tolérance) ou `absentFromBank`. `breakdown` : `beforePeriod` = écart − manquantes − absentes − en attente.
- Suite : `flutter test test/domain/reconciliation/` vert ; lint propre ; suite complète non relancée (baseline +1351, un test banking instable sous charge, sans lien).
- Questions ouvertes : aucune

## Answer

- `lib/domain/reconciliation/gap_review.dart` : `pointAccount(...)` → `GapReview` (`confirmed`, `pointed`, `toConfirm` en `GapPair` avec `offsetDays` ; `missingInApp` en `GapMissing` avec la saisie de même montant la plus proche hors tolérance ; `pendingAtBank`, `absentFromBank`) et `breakdown(appBalance, bankBalance)` → `GapBreakdown` (`gap`, `missing`, `absent`, `pending`, `beforePeriod`, `isExplained`), en centimes.
- `reconciliation.dart` : `_sameLabel` et `_daysBetween` rendus publics (`sameLabel`, `daysBetween`) sans changer `reconcile`.
- Décisions : « en attente » = saisie sans paire datée d'au plus `bankDateDaysAfter` (5) jours avant `today`, inclus, indépendamment de la tolérance (maquette `d >= -5`) ; pointage des transactions bancaires de la plus ancienne à la plus récente, chacune prenant la saisie libre au libellé proche puis la plus proche en date.
- Vérifié : `flutter test test/domain/reconciliation/` +52 verts (15 nouveaux tests dont les chiffres de la maquette, novembre et depuis le 1er octobre) ; suite complète +1362 (baseline +1351), `just lint` propre. Review : ship après correction du seuil d'attente et de l'ordre de parcours.
