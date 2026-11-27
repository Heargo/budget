# Spec : import et sauvegarde (E)

Status: ready-for-agent
Date: 2026-11-27

## But

Faire entrer dans l'app l'historique tenu jusqu'ici dans une autre app de budget (export tableur `.xlsx`), et pouvoir sauvegarder puis restaurer toutes les données de l'app dans un fichier lisible. Le tout depuis une nouvelle section **Données** de l'écran Réglages (maquette : `?screen=settings`).

## Décisions

### Section Données (Réglages)

- Trois lignes, sous « Synchronisation » : **Exporter une sauvegarde**, **Restaurer une sauvegarde**, **Importer un tableur**. Chacune ouvre une feuille (maquette).
- Les fichiers passent par une frontière `FileGateway` (`lib/domain/file_gateway.dart`) : `Future<PickedFile?> pickFile({required List<String> extensions})` et `Future<bool> saveFile({required String suggestedName, required List<int> bytes, required String mimeType})`. Implémentation Android : sélecteur de documents du système (SAF, `file_picker` ou équivalent) ; en test : `FakeFileGateway` en mémoire, override de `fileGatewayProvider`. C'est une nouvelle frontière mockée, à ajouter à `docs/dev/rules.md`.

### Sauvegarde (ADR 0007)

- Format : **JSON UTF-8 indenté** (2 espaces), extension `.json`, nom proposé `budget-AAAA-MM-JJ.json` (date du `Clock`). Détail et exemple dans `docs/adr/0007-sauvegarde-json-lisible.md`.
- Enveloppe : `format: "budget-backup"`, `version: 1` (version du format, indépendante de `schemaVersion` Drift), `exportedAt` (ISO 8601 avec fuseau), `app` (version de l'app), puis une section par type : `accounts`, `categories`, `transactions`, `scheduledPayments`, `annualHabits`, `settings`, `learnedRules`, `bankTransactions`, `reconciliationItems`, `syncState`.
- Champs nommés en clair (camelCase), énumérations en texte (`"expense"`, `"savings"`, `"manual"`), montants en **centimes entiers** dans des champs suffixés `Cents` (`"amountCents": -5400`, ADR 0002), dates du jour en `AAAA-MM-JJ`, horodatages en ISO 8601, couleurs `{"palette": 2}` ou `{"argb": "#FFC8B6F0"}`.
- Jamais de secret : ni clé Keystore, ni id d'application, ni jeton de session Enable Banking (ADR 0004). Après une restauration sur un autre téléphone, il faut reconfigurer l'accès bancaire (B01, B03) ; `bankAccountUid` est gardé pour réassocier les comptes.
- Restauration = **remplacement complet**, dans une seule transaction Drift : soit tout est remplacé, soit rien ne change. Pas de fusion.
- Validation avant d'écrire : `format` reconnu, `version` ≤ version courante (les versions plus anciennes passent par une migration du format), références cohérentes (une opération pointe un compte et une catégorie présents, un virement a ses deux jambes). Sinon : erreur lisible, aucune donnée touchée.
- Un fichier `test/fixtures/backup/v1.json` figé sert de contrat : toute évolution du format doit continuer à le relire.

### Import tableur

- Format source : classeur `.xlsx` à trois feuilles, reconnues par leur nom et leurs en-têtes (pas par leur position) :
  - `Dépenses` et `Revenus` : ligne 1 = titre (« Liste dépenses »), ligne 2 = en-têtes `Date et heure | Catégorie | Compte | Montant dans la devise du compte | Devise du compte | Montant de la transaction dans la devise de la transaction | Devise de la transaction | Balises | Commentaire`, données à partir de la ligne 3.
  - `Transferts` : en-têtes `Date et heure | Sortantes | Entrantes | Montant en devise sortante | Devise sortante | Montant en devise entrante | Devise entrante | Commentaire`.
  - Date = numéro de série Excel (jours depuis le 1899-12-30, partie décimale = heure, ignorée) ; montants positifs, en nombre ; chaînes partagées (`sharedStrings.xml`).
- Lecture par une fonction pure de `lib/domain/import/` sur les octets du fichier (dépendances `archive` + `xml`, pas de paquet tableur complet) → `SpreadsheetImport { expenses, incomes, transfers, accounts, categories, from, to, errors }`.
- Conversion : dépense → montant négatif, revenu → positif, transfert → paire de jambes opposées avec un `transferId` commun (sortante négative, entrante positive). Libellé = commentaire sans espaces de début et de fin ; commentaire vide → nom de la catégorie (virement : « Virement »). Montants en centimes par arrondi de la valeur décimale (`(v * 100).round()`).
- Devises : seule la devise du compte compte (colonne D) ; une ligne dont la devise du compte n'est pas `EUR` est rejetée et listée dans les erreurs. Balises ignorées.
- **Correspondances** (écran d'aperçu) : chaque compte et chaque catégorie du fichier est associé à un existant (nom identique sans casse ni accents par défaut) ou à « Nouveau compte » / « Nouvelle catégorie » (icône par défaut, couleur suivante de la palette, sans budget). L'utilisateur peut changer chaque correspondance. Un compte créé par l'import a un solde d'ouverture de 0 (modifiable ensuite dans Comptes).
- Source des opérations importées : nouvelle valeur `TransactionSource.imported` (badge « Importé »). Une opération importée peut être rapprochée par une transaction bancaire, mais ne produit **jamais** de « Saisie non trouvée » (sinon des années d'historique arriveraient dans la Régularisation).
- **Ré-import sans doublon** : l'id d'une opération importée est déterministe, `imp-` + hash de (feuille, date, compte, montant, catégorie, commentaire, rang parmi les lignes identiques). Réimporter le même fichier, ou un export plus récent qui le recouvre, n'ajoute que les lignes nouvelles.
- **Déjà saisies** : une ligne qui tombe sur une opération existante non importée (même compte après correspondance, même date, même montant) est comptée « déjà saisie » et ignorée par défaut (interrupteur dans l'aperçu).
- L'import s'écrit dans une seule transaction Drift ; il ne touche ni aux paiements programmés ni aux réglages.
- Aucun fichier réel de l'utilisateur dans le dépôt : les tests utilisent un petit classeur synthétique de même structure, `test/fixtures/import/sample.xlsx`, généré par un script versionné (`test/fixtures/import/build_sample.dart` ou `.py`).

## Hors périmètre

Export au format tableur, sauvegarde automatique ou dans le cloud, chiffrement de la sauvegarde, fusion d'une sauvegarde avec les données actuelles, import CSV ou d'autres formats d'app.
