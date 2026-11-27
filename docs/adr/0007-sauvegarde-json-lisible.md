# 0007 Sauvegarde en JSON lisible

Status: accepted (2026-11-27)

La sauvegarde des données de l'app est un **fichier JSON UTF-8 indenté**, que l'utilisateur peut ouvrir et lire dans n'importe quel éditeur.

Écartés : la copie du fichier SQLite (binaire, liée au schéma Drift du moment), le CSV (une table par fichier, pas de types ni de liens entre entités), le YAML (pas de lecteur standard en Dart, ambiguïtés de typage).

## Règles

- Enveloppe versionnée : `format: "budget-backup"` et `version` (entier, version du **format**, indépendante de `schemaVersion` Drift). L'app relit toutes les versions passées (migration du format en mémoire avant écriture) et refuse une version plus récente qu'elle.
- Une section par type de donnée, chaque objet avec des clés nommées en clair. Les identifiants internes sont gardés pour que les liens (compte, catégorie, virement, paiement programmé) survivent.
- Montants en centimes entiers, dans des champs suffixés `Cents` (ADR 0002) : pas de flottant, pas d'arrondi au retour.
- Dates du jour en `AAAA-MM-JJ`, horodatages en ISO 8601 avec fuseau.
- Aucun secret : clé Keystore, id d'application et jetons Enable Banking restent sur l'appareil (ADR 0004).
- Restaurer remplace toutes les données, en une transaction : tout ou rien.

## Exemple (version 1, tronqué)

```json
{
  "format": "budget-backup",
  "version": 1,
  "exportedAt": "2026-11-27T09:14:00+01:00",
  "app": "1.0.0",
  "accounts": [
    { "id": "cc", "name": "Compte courant", "shortName": "Courant", "number": "4821",
      "kind": "current", "color": { "palette": 0 }, "openingBalanceCents": 182000,
      "bankAccountUid": null }
  ],
  "categories": [
    { "id": "courses", "type": "expense", "name": "Courses", "icon": "cart",
      "color": { "palette": 0 }, "monthlyBudgetCents": 65000, "archived": false }
  ],
  "transactions": [
    { "id": "t-0042", "accountId": "cc", "date": "2026-11-26", "amountCents": -4500,
      "categoryId": "resto", "label": "Le Petit Bistrot", "source": "manual",
      "transferId": null, "scheduledPaymentId": null, "bankReference": null }
  ],
  "scheduledPayments": [
    { "id": "sp-loyer", "accountId": "cc", "amountCents": -89000, "categoryId": "logement",
      "label": "Loyer", "kind": "bill",
      "recurrence": { "start": "2026-01-05", "every": 1, "unit": "month", "end": { "kind": "never" } },
      "toAccountId": null, "materializedThrough": "2026-11-05" }
  ],
  "annualHabits": [ { "key": "noel", "enabled": true } ],
  "settings": { "palette": "pastel", "syncOnLaunch": "true" },
  "learnedRules": [ { "pattern": "CB CARREFOUR*", "categoryId": "courses" } ],
  "bankTransactions": [],
  "reconciliationItems": [],
  "syncState": { "lastSync": "2026-11-27T06:02:00+01:00" }
}
```

Le fichier `test/fixtures/backup/v1.json` est le contrat : un test le relit à chaque évolution du format.
