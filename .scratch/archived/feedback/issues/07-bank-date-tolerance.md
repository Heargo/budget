# Tolérance des dates bancaires au rapprochement

Status: resolved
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

## Baseline

`just test-summary` : All tests passed (454).

## Seams

- **Fonction publique de `lib/domain/reconciliation/reconciliation.dart`** `reconcile(bank:, manual:, rules:, today:)`, testée directement en Dart pur : fenêtre [saisie − 2 j, saisie + 5 j] (auto, écart de montant, libellé à lier), candidat le plus proche, virement interne à ±3 j, saisie non trouvée après 7 j. Les tests Z01 existants qui affirment ±3 j ou 5 j sont adaptés aux nouvelles bornes. Attrape chaque borne ; rate la synchro.
- **Cas d'usage `runSync` de `lib/application/sync.dart`** dans un `ProviderContainer` (Drift en mémoire, `FakeBankSource`, `Clock` fixe) : une transaction bancaire datée de saisie + 4 j est rapprochée automatiquement de bout en bout (aucun item ouvert). Attrape un branchement qui contournerait le domaine ; rate Enable Banking.

## Red

- Fichiers de test : `test/domain/reconciliation/reconciliation_test.dart`, `test/application/sync_test.dart` ; adaptés aux nouvelles bornes (Coiffeur du 22 au 20) : `test/helpers/sync_setup.dart`, `test/application/restore_backup_test.dart`
- Lancer : `timeout 150 flutter test test/domain/reconciliation/reconciliation_test.dart test/application/sync_test.dart`
- En échec : 13 tests
  - fenêtre auto, banque −3 j — rapprochée alors qu'elle devrait être hors fenêtre (ancien ±3)
  - fenêtre auto, banque +5 j — non rapprochée (ancien +3 max)
  - saisie le 10, banque le 16 — rapprochée/écart au lieu d'une nouvelle transaction (fenêtre de test à la borne, ancien comportement divergent)
  - le plus proche l'emporte (saisies du 10 et du 12, banque le 12) — LabelToLinkItem au lieu d'un rapprochement auto avec celle du 12
  - libellé à lier jusqu'à +5 j — pas proposé à +5 j
  - saisie du 1er non signalée le 7 — signalée (ancien seuil 5 j)
  - écart de montant, saisie le 27 (banque −3 j) — détecté alors qu'il ne devrait pas
  - écart de montant, saisie le 19 (banque +5 j) — non détecté
  - écart de montant, saisie le 18 (banque +6 j) — détecté à tort
  - virement à 3 jours d'écart — non apparié (exigeait le même jour)
  - sortie le 10 / entrée le 12 — non appariée
  - jambe la plus proche appariée — aucun appariement (même jour exigé)
  - sync_test : transaction banque saisie + 4 j rapprochée de bout en bout — reste ouverte (ancien ±3)

## Green

- Fichiers : `lib/domain/reconciliation/reconciliation.dart`
- Changement : fenêtre asymétrique [saisie − 2 j, saisie + 5 j] (`bankDateDaysBefore/After`) pour l'auto, l'écart de montant et le libellé à lier ; candidat fort le plus proche s'il est seul à cette distance ; virements internes à ±3 j (`transferLegToleranceDays`), paires triées par proximité ; saisie non trouvée à partir de 7 j (`missingAfterDays`).
- Suite : 469 réussis, 0 échoué (baseline 454) ; lint propre ; aucun fichier de test modifié.
- Questions ouvertes : aucune

## Review

Verdict : ship. Consider : constantes publiques à rendre privées ; tri des paires de virements par enregistrements imbriqués peu lisible (voir `.scratch/FOLLOWUPS.md`).

## Answer

`reconcile` (`lib/domain/reconciliation/reconciliation.dart`) : fenêtre asymétrique, date banque ∈ [saisie − 2 j, saisie + 5 j], pour l'auto, l'écart de montant et le libellé à lier ; entre plusieurs candidats forts, le plus proche en date s'il est seul à cette distance (sinon « Libellé à lier ») ; virement interne à ±3 j, paires les plus proches d'abord ; saisie non trouvée à partir de 7 j. Fixtures de synchro adaptées (Coiffeur du 22 au 20). Le choix de `transaction_date` côté Enable Banking est noté dans le spec B pour B04. Vérifié : 13 nouveaux tests (bornes des deux côtés, bout en bout `runSync` à +4 j), `just test-summary` 469 verts, lint propre, E2E `sync_screen` vert.
