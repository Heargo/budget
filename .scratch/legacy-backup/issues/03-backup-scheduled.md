# Paiements réguliers de l'ancienne app

Status: ready-for-agent
Type: task
Blocked by: L02, A02
UI: oui

Spec: `../spec.md` (Paiements réguliers)

## À faire

- `reminding` de type `regularPayments` → paiements programmés (M02) : libellé, montant signé, périodicité (`Quarter` = tous les 3 mois), début, fin, compte, catégorie.
- Aperçu : « N paiements réguliers », avec un interrupteur pour les désactivés (`enabled = 0`, non importés par défaut).
- Pas de doublon : id `imp-mm-<uid>` ; réimporter ne recrée pas un paiement déjà importé.
- Pas de matérialisation des échéances passées.

## Critères d'acceptation

- [ ] Un paiement mensuel de la fixture apparaît dans Comptes › Paiements programmés du bon compte, avec la bonne prochaine échéance.
- [ ] Un paiement trimestriel tombe tous les 3 mois ; un paiement avec `endDate` s'arrête après.
- [ ] Un paiement désactivé n'est importé que si l'interrupteur est actif.
- [ ] Aucune opération passée n'est créée par l'import des paiements.
- [ ] La prévision du solde (P03) tient compte des paiements importés.
