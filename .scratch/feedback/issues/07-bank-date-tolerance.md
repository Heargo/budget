# Tolérance des dates bancaires au rapprochement

Status: ready-for-agent
Type: task
Blocked by: aucun
UI: non

Spec: `../spec.md` (Tolérance des dates bancaires) ; règles d'origine : `../../archived/reconciliation/spec.md`

## À faire

- `lib/domain/reconciliation/reconciliation.dart` :
  - fenêtre de date asymétrique, date banque ∈ [saisie − 2 j, saisie + 5 j], pour le rapprochement auto, l'écart de montant et le libellé à lier (remplace `_dateTolerance = 3`) ;
  - entre plusieurs candidats forts, la date la plus proche l'emporte si elle est seule à cette distance ;
  - virement interne : jambes à ±3 jours l'une de l'autre (au lieu de 0) ; à distance égale, la paire la plus proche ;
  - saisie non trouvée après 7 jours (au lieu de 5).
- Constantes nommées et documentées.

## Critères d'acceptation

- [ ] Saisie le 10, banque le 13 (même montant, libellé proche) → rapprochée auto ; banque le 15 → rapprochée ; banque le 16 → nouvelle transaction.
- [ ] Saisie le 10, banque le 8 → rapprochée ; banque le 7 → non.
- [ ] Deux saisies identiques le 10 et le 12, banque le 12 → rapprochée avec celle du 12.
- [ ] Sortie le 10 sur un compte, entrée le 12 sur un autre (montants opposés) → virement interne.
- [ ] Saisie manuelle du 1er, sans banque : non signalée le 7, signalée le 8.
- [ ] Les tests existants de Z01 / Z02 adaptés aux nouvelles bornes passent.
