# Spec : rapprochement et régularisation (Z)

Status: ready-for-agent
Date: 2026-11-27

## But

Rapprocher les transactions bancaires des saisies manuelles, apprendre des choix de l'utilisateur, et lui présenter ce qui reste à décider (écran Régularisation de la maquette). Avant les tickets B, les transactions bancaires viennent d'une source simulée.

## Décisions

- `BankTransaction { reference, accountId, bookingDate, amount, rawLabel }` (référence unique par compte, sert à dédupliquer).
- Normalisation du libellé : majuscules, sans accents, sans préfixes `CB`, `PRLV SEPA`, `VIR SEPA`, sans chiffres de fin ni dates.
- Rapprochement automatique (sans question) : même compte, même montant, date à ±3 jours, et (libellé normalisé proche OU règle apprise qui pointe la saisie / sa catégorie) ; un seul candidat.
- Cas à décider (`ReconciliationItem`) :
  - **Nouvelle transaction** : aucune saisie candidate → Ajouter (catégorie proposée par règle apprise) / Ignorer.
  - **Écart de montant** : même compte, date à ±3 jours, libellé proche, montant différent → Corriger au montant banque / Garder la saisie.
  - **Libellé à lier** : même montant et date, libellé différent → Lier + créer une règle / Lier.
  - **Virement interne** : deux transactions opposées le même jour entre deux comptes de l'utilisateur → Lier en virement / Séparer.
  - **Saisie non trouvée** : saisie manuelle sans transaction bancaire après 5 jours → Payé en espèces / Supprimer.
- Règle apprise : motif (libellé normalisé avec `*`) → catégorie (et éventuellement libellé d'affichage). Créée par « Lier + créer une règle » et par les corrections de catégorie d'une opération bancaire.
- La source simulée (`FakeBankSource`) rejoue `test/fixtures/bank/*.json` (et en démo les 5 cas de la maquette : SNCF CONNECT −67, SUMUP *LE PETIT BIS −54 vs saisie 45, PAYPAL *SPOTIFY −10,99, VIR SEPA VERS LIVRET A −300 / +300, saisie Coiffeur −25 du 22/11).
