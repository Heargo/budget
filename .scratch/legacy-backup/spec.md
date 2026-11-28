# Spec : import de la sauvegarde de l'ancienne app (L)

Status: ready-for-agent
Date: 2026-11-28

## But

Importer la sauvegarde complète de l'ancienne app de budget (celle dont vient l'export tableur d'E04), et pas seulement son export tableur : tout l'historique, les soldes réels des comptes, les catégories avec leurs budgets, et les paiements réguliers. Avec le seul tableur, les soldes des comptes sont faux (comptes créés à 0) et l'historique est limité à la période exportée.

## Le format (rétro-ingénierie d'une vraie sauvegarde)

Fichier `*.mmbackup` (ou renommé : l'utilisateur a dû le renommer en `.txt` pour pouvoir le sélectionner sur son téléphone). On ne se fie donc **pas à l'extension**, mais au contenu.

- **Conteneur** : quelques octets d'en-tête (8 × `0x08` dans l'exemple), puis une archive **zip**. On cherche la première signature `PK\x03\x04` et on décode à partir de là. L'archive contient :
  - `backup_meta` : JSON `{"version":1,"hash":"<sha256>"}`. On refuse une version autre que 1. Le hash n'est pas vérifié : on ne sait pas sur quoi il porte.
  - `MyFinance.db` : base **SQLite**.
- **Tables utiles** (les autres sont ignorées : `sync_*`, `app_notifications_*`, `user_profile`, `colors`, `rates`…). On ignore toutes les lignes `isRemoved = 1`.
  - `account(uid, title, icon, color, currencyCode, isActive, isArchived, ignoreInBalance, position, comment)`. Le compte `uid = 'main'` a un `title` vide : son nom affiché est « Principal », comme dans l'export tableur.
  - `account_balance(uid, value)` : **solde actuel** du compte, en centimes.
  - `category(uid, title, type 'Expense'|'Income', icon, color, limitAmount, isArchived, position)`. `limitAmount` est le budget mensuel en centimes (0 = pas de budget). `color` = ARGB en entier.
  - `` `transaction`(uid, type 'Expense'|'Income', amountInAccountCurrency, accountCurrencyCode, date 'YYYY-MM-DD', comment) ``. Montants positifs, en centimes, le signe vient de `type`.
  - `transfer(uid, fromAmount, fromCurrencyCode, toAmount, toCurrencyCode, date, comment)`. `toAmount` null = même montant que `fromAmount` ; `toCurrencyCode` null = même devise que `fromCurrencyCode` (cas de tous les virements de la vraie sauvegarde).
  - `sync_link(entityType, entityUid, otherType, otherUid, isRemoved)` : les liens. `Transaction` → `Account` / `Category` ; `Transfer` → `FromAccount` / `ToAccount` ; `Reminding` → `Account` / `Category`. Seuls les liens `isRemoved = 0` comptent.
  - `reminding(uid, title, text, period 'Day'|'Week'|'Month'|'Quarter'|'Year', transactionType, startDate, endDate, enabled, amount, remindingType, addAutomatically)` : `remindingType = 'regularPayments'` est un paiement régulier ; `'reminding'` est un simple rappel, ignoré.
- **Données personnelles** : la base contient aussi le profil du compte de l'ancienne app (e-mail, nom, identifiants). On ne lit jamais `user_profile`, `user`, `sync_*`, et aucun vrai fichier n'entre dans le dépôt. Les tests utilisent une sauvegarde **synthétique**, générée par un script versionné (`test/fixtures/legacy/build_sample.py`, `sqlite3` + `zipfile` de la bibliothèque standard), avec les mêmes tables et les mêmes particularités.

## Décisions

- **Un seul point d'entrée** dans Réglages › Données : « Importer un tableur » devient « Importer depuis une autre app ». Il accepte n'importe quel fichier (`FileType.any`) et reconnaît le contenu : classeur `.xlsx` (E03) ou sauvegarde (zip qui contient `MyFinance.db`, même précédé d'un en-tête). Sinon : « Fichier non reconnu ».
- **Lecture** dans `lib/data/import/` (SQLite, donc pas dans `lib/domain/`) : octets → fichier temporaire → paquet `sqlite3` (déjà tiré par Drift ; à déclarer dans `pubspec.yaml`), lecture seule, fichier supprimé ensuite. Résultat : un modèle du domaine, `LegacyBackup { accounts, categories, entries, transfers, scheduled, errors }`, sans dépendance SQLite.
- **Réutiliser l'aperçu et les correspondances d'E04** : mêmes écrans, mêmes règles (nom identique sans casse ni accents, sinon « Nouveau compte » / « Nouvelle catégorie »), même écriture dans une seule transaction Drift, même source `TransactionSource.imported`. L'aperçu affiche en plus la période complète et le nombre de paiements réguliers.
- **Ids stables** : `imp-mm-<uid>` (virements : `imp-mm-<uid>:out` / `:in`). Réimporter une sauvegarde plus récente n'ajoute que les nouvelles opérations.
- **Pas de doublon avec un import tableur déjà fait** : une opération de la sauvegarde qui correspond à une opération déjà importée d'un tableur (même compte après correspondance, même date, même montant signé, même libellé) est considérée comme déjà importée. Le cas existe chez l'utilisateur : il a importé le tableur de novembre 2026.
- **Soldes** : un compte **créé** par l'import reçoit un solde d'ouverture de `account_balance.value − somme de ses mouvements importés`, pour que son solde dans l'app soit égal au solde de l'ancienne app. Un compte **existant** garde son solde d'ouverture, mais l'aperçu affiche l'écart (solde dans l'ancienne app et solde ici après import) ; un interrupteur « Ajuster le solde d'ouverture » le corrige. `account_balance` est le solde actuel (confirmé par l'utilisateur sur sa sauvegarde).
- **Catégories créées** : nom, type, couleur (ARGB → `ColorRef` personnalisée), budget mensuel = `limitAmount` (0 → pas de budget), archivée si `isArchived`. Icône : table de correspondance des icônes de l'ancienne app (`products`, `cafe`, `transport`, `home`, `heart`, `present`…) vers les nôtres, icône par défaut sinon.
- **Comptes créés** : nom, couleur ARGB, type déduit de l'icône (`piggy_bank` → épargne, sinon courant). Les comptes inactifs ou archivés sans aucune opération ne sont pas proposés.
- **Opération sans catégorie** (liens absents ou vers une catégorie supprimée) : importée sans catégorie, comptée dans l'aperçu.
- **Devises** : seules les opérations en EUR sont importées (`accountCurrencyCode`, ou `fromCurrencyCode` / `toCurrencyCode` d'un virement) ; les autres sont rejetées et listées, comme en E03.
- **Paiements réguliers** (L03) : les `reminding` de type `regularPayments` deviennent des paiements programmés (M02) : libellé = `text`, sinon `title` ; montant signé selon `transactionType` ; périodicité `Day` / `Week` / `Month` / `Quarter` (tous les 3 mois) / `Year` ; début = `startDate` ; fin = `endDate` ; compte et catégorie par `sync_link` ; `enabled = 0` → non importé par défaut (interrupteur). Échéances passées non matérialisées : l'historique les contient déjà.

## Hors périmètre

Pièces jointes, étiquettes (`tag`), rappels simples, multi-devise, export vers ce format.
