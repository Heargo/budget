# Moteur de rapprochement (domaine)

Status: resolved
Type: task
Blocked by: M01
UI: non

Spec: `../spec.md`

## À faire

- `lib/domain/reconciliation/` : `normalizeLabel`, `LearnedRule` (+ `matches`), `reconcile({bank, manual, rules, today})` → `ReconciliationResult { autoMatches, items }`.

## Critères d'acceptation

- [x] `normalizeLabel("CB CARREFOUR CITY PARIS 11 26/11")` = `CARREFOUR CITY PARIS`.
- [x] Les 5 cas de la maquette donnent chacun le bon type d'item ; Carrefour City −23,40 (saisie et banque) est rapproché automatiquement.
- [x] Deux saisies candidates identiques → pas d'auto-rapprochement, un item « Libellé à lier ».
- [x] Une règle `PAYPAL *SPOTIFY*` → Abonnements rapproche automatiquement la transaction suivante.
- [x] Une saisie de 4 jours sans banque n'est pas encore « non trouvée » ; à 5 jours, oui.

## Baseline

`just test-summary` (develop, après R02) : 300 passed, 0 failed. `just e2e-summary` : 16 passed (107 s).

## Seams

- **Fonctions et types purs de `lib/domain/reconciliation/`** (`normalizeLabel`, `LearnedRule.matches`, `reconcile({bank, manual, rules, today})`, `today` en paramètre, données construites dans le test) : attrape la normalisation du libellé, les 5 types d'items de la maquette, l'auto-rapprochement de Carrefour City −23,40, deux candidates identiques → « Libellé à lier », la règle `PAYPAL *SPOTIFY*` → Abonnements, et la saisie non trouvée à 5 jours mais pas à 4 ; rate la persistance et l'UI (Z02, Z03).

## Red

- Fichiers de test : `test/domain/reconciliation/reconciliation_test.dart`
- Lancer : `timeout 120 flutter test test/domain/reconciliation/reconciliation_test.dart`
- API attendue (import `package:budget/domain/reconciliation/reconciliation.dart`) : `BankTransaction{reference, accountId, bookingDate, amount, rawLabel}`, `LearnedRule(pattern, categoryId)` + `matches(String)`, `normalizeLabel`, `reconcile(...)` → `ReconciliationResult{autoMatches (AutoMatch{bank, manual}), items}`, items `NewTransactionItem{bank, suggestedCategoryId}`, `AmountMismatchItem{bank, manual}`, `LabelToLinkItem{bank, candidates}`, `InternalTransferItem{outgoing, incoming}`, `MissingEntryItem{manual}`.
- En échec : 16 tests (le fichier ne compile pas : `reconciliation.dart`, `BankTransaction`, `LearnedRule`, `normalizeLabel`, `reconcile` et les types d'items n'existent pas), un par comportement :
  - normalizeLabel : préfixe CB, chiffres de fin et date ; majuscules, accents, préfixes SEPA
  - LearnedRule.matches : motif à joker ; autre libellé refusé
  - reconcile : Carrefour −23,40 auto-rapproché ; ±3 jours ; pas entre comptes ; nouvelle transaction ; catégorie suggérée par règle ; écart de montant ; libellé à lier ; deux candidates identiques ; règle Spotify → auto ; virement interne ; non trouvée à 4 jours (non) et 5 jours (oui) ; les 5 cas de la maquette

## Green

- Fichiers : `lib/domain/reconciliation/reconciliation.dart`
- Changement : `normalizeLabel`, `LearnedRule.matches` (joker `*`), types d'items scellés et `reconcile` en Dart pur. Candidates = même compte, même montant, ±3 jours ; libellé identique (normalisé, inclusion) ou règle apprise + même catégorie → auto-rapprochement si une seule candidate forte, sinon « Libellé à lier » ; même jour + libellé, autre montant → écart ; mouvements opposés même jour sur deux comptes → virement interne ; sinon nouvelle transaction (catégorie suggérée par règle) ; saisie sans banque à ≥ 5 jours → non trouvée.
- Suite : 317 réussis, 0 échoués (baseline 300 + 17 nouveaux) ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : aucune

### Ajouts après review (implémentation existante : 3 rouges sur 6 tests ajoutés, 24 au total)

- Lancer : `timeout 120 flutter test test/domain/reconciliation/reconciliation_test.dart`
- ROUGE — amount mismatch is detected at 3 days apart : saisie 22/11, banque 24/11, `today` 24/11 → l'implémentation rend un `NewTransactionItem` au lieu d'un `AmountMismatchItem`.
- ROUGE — rule applies to the normalized label (CB prefix) : `CB PAYPAL *SPOTIFY 26/11` + saisie Abonnements → pas d'auto-rapprochement (la règle n'est pas appliquée au libellé normalisé).
- ROUGE — exact bank wins over mismatching one (exact first: false) : avec la banque à écart listée avant l'exacte, l'exacte n'est pas rapprochée (`autoMatches` vide).
- vert — no amount mismatch at 4 days apart ; opposite movements on the same account ; opposite movements one day apart ; exact bank wins (exact first: true).

## Review

Premier passage : fix first. Écart de montant limité au même jour au lieu de ±3 jours (spec) ; règles apprises appliquées au libellé brut au lieu du libellé normalisé ; résultat dépendant de l'ordre de `bank` ; pas de cas négatif pour le virement interne. Tests ajoutés (red), moteur corrigé (green). Second passage : borne des 3 jours mal testée (2 jours) ; corrigée par l'orchestrateur (saisie au 21/11). Consider reportés dans `.scratch/FOLLOWUPS.md`.

## Answer

- `lib/domain/reconciliation/reconciliation.dart` (Dart pur) : `BankTransaction`, `normalizeLabel` (majuscules, sans accents, sans préfixes `CB` / `PRLV SEPA` / `VIR SEPA`, sans dates ni chiffres de fin), `LearnedRule.matches` (joker `*`, sur libellé normalisé), `reconcile({bank, manual, rules, today})` → `ReconciliationResult { autoMatches, items }`.
- Ordre : d'abord tous les rapprochements exacts (même compte, même montant, ±3 jours, libellé proche ou règle apprise vers la catégorie ; une seule candidate), puis les écarts de montant (±3 jours, libellé proche), puis virements internes (opposés, même jour, deux comptes), nouvelles transactions (catégorie suggérée par règle), et saisies non trouvées (≥ 5 jours).
- Vérifié : 324 passed (baseline 300), `just lint` propre. Pas d'UI ni d'E2E.
