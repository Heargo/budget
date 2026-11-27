# Spec : modèle et données (M)

Status: ready-for-agent
Date: 2026-11-27

## But

Les types du domaine, la base Drift, les dépôts, l'horloge, et un jeu de données de démo qui reproduit la maquette (utilisé par `just run`, les tests widget et les E2E).

## Décisions

- `Money` : centimes (`int`), opérations `+ - unary-`, `abs`, `format(locale)` (`1 842,30 €`, `−54,20 €` avec le signe moins typographique, `+18,50 €` sur demande).
- `Account { id, name, shortName, number (4 derniers chiffres), kind (current|joint|savings), colorRef, openingBalance, bankAccountUid? }`. Le solde courant = solde d'ouverture + somme des transactions.
- `Category { id, type (expense|income), name, iconId, colorRef, monthlyBudget?, archived }`. `ColorRef` = `palette(index 0..7)` ou `custom(argb)`.
- `Transaction { id, accountId, date, amount (Money signé), categoryId?, label, source (manual|bank|matched), transferId?, scheduledPaymentId?, bankReference? }`.
- `Clock` (interface `now()`), `SystemClock`, `FixedClock` ; `clockProvider`.
- Tables Drift : `accounts`, `categories`, `transactions`, `settings` (clé/valeur), puis les features ajoutent les leurs.
- `DemoData` (`lib/data/demo/demo_data.dart`) : comptes Compte courant •• 4821 (2 148,62 €), Compte joint •• 1307 (964,10 €), Livret A •• 0954 (8 420,00 €) ; catégories de dépense Courses, Logement, Transport, Restaurants, Loisirs, Abonnements, Santé, Divers (budgets 650/900/200/250/200/70/80/100 €) et de revenu Salaire, Remboursement, Autre revenu ; transactions de novembre 2026 de la maquette (Compte courant : courses 312,40, logement 890, transport 148,60, restos 184,30, loisirs 96, abos 58,97, santé 42 ; joint : courses 214,50, restos 62, loisirs 21, santé 12,80) dont les 7 dernières opérations affichées (Boulangerie −4,20 manuel le 27/11, Carrefour City −23,40 rapproché le 26/11…). Les soldes d'ouverture sont calculés pour que les soldes courants égalent ceux de la maquette.
