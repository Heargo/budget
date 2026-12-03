# Pointage d'un compte avec l'historique de la banque (domaine)

Status: ready-for-agent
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

- [ ] Saisie `matched` avec `bankReference` présente dans l'historique ⇒ `confirmed`, quel que soit le décalage.
- [ ] Carrefour −62,15 le 17/11 et `CB CARREFOUR CITY` −62,15 le 19/11, tolérance 7 ⇒ `pointed` (décalage +2 j).
- [ ] Amazon −34,99 le 11/11, `CB AMAZON PAYMENTS` −34,99 le 15/11 : tolérance 3 ⇒ une manquante (avec Amazon signalée à 4 j) et une absente ; tolérance 7 ⇒ pointée.
- [ ] Resto midi −14,50 le 20/11, `CB SUMUP *CHEZ PAUL` −14,50 le 21/11 ⇒ `toConfirm` ; la même paire dans `rejected` ⇒ une manquante et une absente.
- [ ] Deux saisies de même montant et même libellé à 1 et 3 jours d'une transaction ⇒ la plus proche est pointée, l'autre reste libre.
- [ ] Saisies sans paire datées du 25/11 et du 26/11 (today 27/11) ⇒ `pendingAtBank` ; du 12/11 ⇒ `absentFromBank`.
- [ ] Jeu de la maquette (Compte courant, novembre, tolérance 7, app 2 148,62 €, banque 2 064,02 €) ⇒ écart +84,60 € = manquantes +88,40 + absentes −9,50 + en attente −39,30 + avant la période +45,00 ; depuis le 1er octobre ⇒ avant la période 0, manquantes +133,40.
- [ ] Ne reste que des saisies en attente ⇒ `isExplained` ; une paire à confirmer restante ⇒ non expliqué.
