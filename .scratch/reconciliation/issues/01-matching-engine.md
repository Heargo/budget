# Moteur de rapprochement (domaine)

Status: ready-for-agent
Type: task
Blocked by: M01
UI: non

Spec: `../spec.md`

## À faire

- `lib/domain/reconciliation/` : `normalizeLabel`, `LearnedRule` (+ `matches`), `reconcile({bank, manual, rules, today})` → `ReconciliationResult { autoMatches, items }`.

## Critères d'acceptation

- [ ] `normalizeLabel("CB CARREFOUR CITY PARIS 11 26/11")` = `CARREFOUR CITY PARIS`.
- [ ] Les 5 cas de la maquette donnent chacun le bon type d'item ; Carrefour City −23,40 (saisie et banque) est rapproché automatiquement.
- [ ] Deux saisies candidates identiques → pas d'auto-rapprochement, un item « Libellé à lier ».
- [ ] Une règle `PAYPAL *SPOTIFY*` → Abonnements rapproche automatiquement la transaction suivante.
- [ ] Une saisie de 4 jours sans banque n'est pas encore « non trouvée » ; à 5 jours, oui.
